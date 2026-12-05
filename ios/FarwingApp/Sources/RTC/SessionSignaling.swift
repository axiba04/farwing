import Foundation
import FarwingProtocol
import FarwingNetwork

enum SignalingState: Equatable, Sendable { case connecting, ready(Int64), reconnecting, closed }
protocol SessionSignaling: Sendable {
    var events: EventStream<RealtimeJSON.Envelope> { get }
    var state: EventStream<SignalingState> { get }
    func connect() async throws
    func send(_ envelope: RealtimeJSON.Envelope) async throws
    func request(_ envelope: RealtimeJSON.Envelope) async throws -> RealtimeJSON.Envelope
    func leave(_ sid: String, reason: String) async
    func close() async
}
actor WebSocketSessionSignaling: SessionSignaling {
    nonisolated let events: EventStream<RealtimeJSON.Envelope>
    nonisolated let state = EventStream<SignalingState>(initial: .connecting)
    private let realtime: RealtimeClient, shared: Bool
    private var observer: Task<Void, Never>?
    init(_ realtime: RealtimeClient, shared: Bool = false) { self.realtime = realtime; self.shared = shared; events = realtime.events }
    func connect() async throws {
        if observer == nil {
            observer = Task {
                for await value in realtime.state.stream() {
                    if Task.isCancelled { return }
                    switch value {
                    case .idle, .connecting: state.emit(.connecting)
                    case .ready(_, let revision): state.emit(.ready(revision))
                    case .reconnecting: state.emit(.reconnecting)
                    case .closed: state.emit(.closed)
                    }
                }
            }
        }
        try await realtime.start()
        try await withTimeout(45_000) {
            for await value in self.state.stream() {
                if case .ready = value { return }
                if value == .closed { throw OperationError.closed }
            }
            throw CancellationError()
        }
    }
    func send(_ envelope: RealtimeJSON.Envelope) async throws { try await realtime.send(envelope) }
    func request(_ envelope: RealtimeJSON.Envelope) async throws -> RealtimeJSON.Envelope { try await realtime.request(envelope) }
    func leave(_ sid: String, reason: String) async { if shared { try? await send(RealtimeJSON.Envelope(type: RealtimeType.SESSION_LEAVE, sid: sid)) } }
    func close() async { observer?.cancel(); observer = nil; if !shared { await realtime.close() }; state.emit(.closed) }
}
protocol DirectSignalingLink: Sendable {
    func send(_ envelope: RealtimeJSON.Envelope) async throws
    func receive() async throws -> RealtimeJSON.Envelope
    func close()
}
extension DirectConnection: DirectSignalingLink {}
actor DirectSessionSignaling: SessionSignaling {
    nonisolated let events = EventStream<RealtimeJSON.Envelope>()
    nonisolated let state = EventStream<SignalingState>(initial: .connecting)
    private let connection: any DirectSignalingLink
    private var reader: Task<Void, Never>?
    private var pending: [String: CheckedContinuation<RealtimeJSON.Envelope, Error>] = [:]
    private var closed = false
    init(_ connection: any DirectSignalingLink) { self.connection = connection }
    func connect() throws {
        guard !closed else { throw OperationError.closed }
        guard reader == nil else { return }
        state.emit(.ready(1))
        reader = Task {
            do {
                while !Task.isCancelled {
                    let frame = try await connection.receive()
                    if let id = frame.re, let continuation = pending.removeValue(forKey: id) {
                        if frame.type == RealtimeType.ERROR {
                            do { continuation.resume(throwing: FarwingApiException(nil, try frame.body(ErrorBody.self))) }
                            catch { continuation.resume(throwing: error) }
                        }
                        else { continuation.resume(returning: frame) }
                    } else { events.emit(frame) }
                }
            } catch { await close() }
        }
    }
    func send(_ envelope: RealtimeJSON.Envelope) async throws { try await connection.send(envelope) }
    func request(_ envelope: RealtimeJSON.Envelope) async throws -> RealtimeJSON.Envelope {
        guard !closed, reader != nil, pending.count < 256 else { throw OperationError.closed }
        let id = UUID().uuidString.lowercased(); var frame = envelope; frame.id = id; frame.re = nil
        let outgoing = frame
        let timer = Task { try? await sleepMilliseconds(15_000); if !Task.isCancelled { finish(id, .failure(OperationError.timeout)) } }
        defer { timer.cancel() }
        return try await withTaskCancellationHandler(operation: {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                pending[id] = continuation
                Task { do { try await send(outgoing) } catch { finish(id, .failure(error)) } }
            }
        }, onCancel: { Task { await self.finish(id, .failure(CancellationError())) } })
    }
    private func finish(_ id: String, _ result: Result<RealtimeJSON.Envelope, Error>) { pending.removeValue(forKey: id)?.resume(with: result) }
    func leave(_ sid: String, reason: String) async {
        if var message = try? RealtimeJSON.Envelope.of(RealtimeType.SESSION_END, body: RealtimeJSON.SessionEnd(reason: reason)) { message.sid = sid; try? await send(message) }
    }
    func close() async {
        guard !closed else { return }; closed = true
        connection.close(); reader?.cancel(); reader = nil
        let outstanding = pending.values; pending.removeAll(); outstanding.forEach { $0.resume(throwing: OperationError.closed) }; state.emit(.closed)
    }
}
struct SessionAdmission: Sendable {
    let signaling: any SessionSignaling
    var sessionId: String?
    var expectedHostId: String
    var expectedPublicKey: String?
    var pakeKey: Data?
    var forwardingApi: FarwingApiClient?
}
typealias SessionConnector = @Sendable () async throws -> SessionAdmission
private actor InitialSessionTicket {
    private var initial: String?
    init(_ ticket: String) { initial = ticket.isEmpty ? nil : ticket }
    func next(api: FarwingApiClient, sid: String) async throws -> String {
        if let initial { self.initial = nil; return initial }; return try await api.refreshSessionTicket(sessionId: sid).ticket
    }
}
enum SessionConnectors {
    static func device(_ connection: ServerConnection, presence: RealtimeClient?, deviceId: String, purpose: API.Purpose, visit: String) -> SessionConnector {
        return {
            let ticket = try await connection.api.createSession(request: API.CreateSessionRequest(targetDeviceId: deviceId, purpose: purpose, presence: presence != nil, visit: visit))
            guard ticket.target.deviceId.isEmpty || ticket.target.deviceId == deviceId else { throw AppFailure("远端设备身份不匹配") }
            if let presence { return SessionAdmission(signaling: WebSocketSessionSignaling(presence, shared: true), sessionId: ticket.sessionId, expectedHostId: deviceId, expectedPublicKey: ticket.target.publicKey.isEmpty ? nil : ticket.target.publicKey, forwardingApi: connection.api) }
            return try admission(ticket, connection: connection, id: deviceId, publicKey: ticket.target.publicKey, pake: nil)
        }
    }
    static func assist(_ connection: ServerConnection, target: String, accessCode: String?, visit: String) -> SessionConnector {
        return {
            let reference = target.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "").lowercased()
            let short = reference.range(of: #"^[0-9]{9}$"#, options: .regularExpression) != nil
            guard short || reference.range(of: #"^[a-z2-7]{16}$"#, options: .regularExpression) != nil else { throw AppFailure("请输入 9 位协助设备号") }
            let states = accessCode.flatMap { $0.isEmpty ? nil : $0 }.map { code in (0..<Spake2.assistPakeSlots).map { _ in Spake2.start(code) } } ?? []
            let pending = try await connection.api.assistJoin(request: API.AssistJoinRequest(connectId: short ? reference : "", deviceId: short ? "" : reference, pake: states.map { $0.encodedMessage() }))
            do {
                let shared = try assistKey(pending, states: states)
                let confirm = shared.map { Spake2.keyConfirm(key: $0, role: "controller", requestId: pending.requestId) } ?? ""
                let joined = try await connection.api.assistAccept(id: pending.requestId, request: API.AssistAcceptRequest(keyConfirm: confirm, visit: visit))
                try SdpHelper.verifyIdentity(deviceId: joined.host.deviceId, publicKey: joined.host.publicKey, expected: short ? nil : reference)
                return try admission(joined.session, connection: connection, id: joined.host.deviceId, publicKey: joined.host.publicKey, pake: shared)
            } catch {
                let cleanup = Task.detached { _ = try? await withTimeout(2_000) { try await connection.api.assistCancel(id: pending.requestId) } }; await cleanup.value
                throw error
            }
        }
    }
    static func assistKey(_ pending: API.AssistPending, states: [Spake2]) throws -> Data? {
        if pending.trusted || pending.mode == .confirmation { return nil }
        guard !states.isEmpty else { throw AppFailure("请输入访问码") }
        for index in states.indices where pending.pake.indices.contains(index) && pending.keyConfirm.indices.contains(index) {
            if let key = try? states[index].finish(pending.pake[index]), Spake2.keyConfirmMatches(key: key, role: "host", requestId: pending.requestId, received: pending.keyConfirm[index]) { return key }
        }
        throw AppFailure("访问码不正确")
    }
    private static func admission(_ ticket: API.SessionTicket, connection: ServerConnection, id: String, publicKey: String, pake: Data?) throws -> SessionAdmission {
        let initial = InitialSessionTicket(ticket.ticket)
        let rt = try RealtimeClient(endpoint: connection.websocket(), connectTimeoutMs: max(1, Int64(ticket.connectTimeoutMs)), retryDelayMs: min(30_000, max(1, Int64(ticket.retryDelayMs))),
            ticketProvider: { try await initial.next(api: connection.api, sid: ticket.sessionId) }, socketFactory: { URLSessionRealtimeSocket(session: connection.socketSession, request: $0) })
        return SessionAdmission(signaling: WebSocketSessionSignaling(rt), sessionId: ticket.sessionId, expectedHostId: id, expectedPublicKey: publicKey.isEmpty ? nil : publicKey, pakeKey: pake, forwardingApi: connection.api)
    }
}
