import Foundation
import FarwingProtocol

public protocol RealtimeSocket: Sendable {
    func send(_ text: String) async throws
    func receive(timeoutMs: Int64) async throws -> String
    func close(code: Int)
    var closeCode: Int? { get }
}

public final class URLSessionRealtimeSocket: RealtimeSocket, @unchecked Sendable {
    private let task: URLSessionWebSocketTask
    public init(session: URLSession, request: URLRequest) {
        task = session.webSocketTask(with: request); task.maximumMessageSize = Limits.MAX_WS_FRAME; task.resume()
    }
    public var closeCode: Int? { let code = task.closeCode.rawValue; return code == 0 ? nil : code }
    public func close(code: Int) { task.cancel(with: .init(rawValue: code) ?? .goingAway, reason: nil) }
    public func send(_ text: String) async throws { try await task.send(.string(text)) }
    public func receive(timeoutMs: Int64) async throws -> String {
        try await withTaskCancellationHandler(operation: {
            try await withThrowingTaskGroup(of: String.self) { group in
                group.addTask {
                    let incoming = try await self.task.receive()
                    switch incoming {
                    case .string(let text): return text
                    case .data: throw WireError.malformed("binary realtime frame")
                    @unknown default: throw WireError.malformed("unknown realtime frame")
                    }
                }
                group.addTask { try await sleepMilliseconds(timeoutMs); self.close(code: 1001); throw OperationError.timeout }
                defer { group.cancelAll() }
                return try await group.next()!
            }
        }, onCancel: { self.close(code: 1001) })
    }
}

public actor RealtimeClient {
    public struct Close: Equatable, Sendable {
        public var code: Int?; public var reason: String; public var reconnectable: Bool
        public init(code: Int?, reason: String, reconnectable: Bool) { self.code = code; self.reason = reason; self.reconnectable = reconnectable }
    }
    public enum State: Equatable, Sendable {
        case idle, connecting, ready(RealtimeJSON.Hello, revision: Int64), reconnecting(delayMs: Int64, lastClose: Close), closed(Close)
    }
    public typealias SocketFactory = @Sendable (URLRequest) async throws -> any RealtimeSocket
    public nonisolated let state = EventStream<State>(initial: .idle)
    public nonisolated let events = EventStream<RealtimeJSON.Envelope>()
    private let endpoint: URL, factory: SocketFactory, ticketProvider: @Sendable () async throws -> String
    private let connectTimeoutMs: Int64, retryDelayMs: Int64, maxReconnectDelayMs: Int64
    private var task: Task<Void, Never>?, active: (any RealtimeSocket)?
    private var stopped = false, ready = false
    private var resumeToken: String?, revision: Int64 = 0
    private var pending: [String: CheckedContinuation<RealtimeJSON.Envelope, Error>] = [:]
    public init(endpoint: URL, connectTimeoutMs: Int64 = 10_000, retryDelayMs: Int64 = 1_000, maxReconnectDelayMs: Int64 = 30_000,
                ticketProvider: @escaping @Sendable () async throws -> String, socketFactory: @escaping SocketFactory) throws {
        guard var parts = URLComponents(url: endpoint, resolvingAgainstBaseURL: false), parts.scheme == "https", parts.host != nil,
              parts.user == nil, parts.password == nil, connectTimeoutMs > 0, retryDelayMs > 0, retryDelayMs <= maxReconnectDelayMs else { throw WireError.malformed("realtime endpoint") }
        parts.scheme = "wss"; self.endpoint = parts.url!; self.connectTimeoutMs = connectTimeoutMs; self.retryDelayMs = retryDelayMs
        self.maxReconnectDelayMs = maxReconnectDelayMs; self.ticketProvider = ticketProvider; factory = socketFactory
    }
    public func start() throws {
        guard !stopped else { throw OperationError.closed }
        if task == nil { task = Task { await self.connectLoop() } }
    }
    public func close() async {
        guard !stopped else { return }; stopped = true
        if ready { try? await send(RealtimeJSON.Envelope(type: RealtimeType.BYE)) }
        active?.close(code: RealtimeClose.NORMAL); active = nil; ready = false; task?.cancel(); task = nil
        failPending(OperationError.closed); state.emit(.closed(Self.classify(code: RealtimeClose.NORMAL, reason: "closed by client")))
    }
    public func send(_ message: RealtimeJSON.Envelope) async throws {
        guard ready, let active else { throw OperationError.unavailable }
        try await active.send(Self.encode(message))
    }
    public func request(_ envelope: RealtimeJSON.Envelope, timeoutMs: Int64 = 10_000) async throws -> RealtimeJSON.Envelope {
        guard ready, active != nil else { throw OperationError.unavailable }
        guard pending.count < 256 else { throw OperationError.overflow }
        let id = UUID().uuidString.lowercased(); var message = envelope; message.id = id; message.re = nil
        let outgoing = message
        let timer = Task { try? await sleepMilliseconds(timeoutMs); if !Task.isCancelled { self.complete(id, .failure(OperationError.timeout)) } }
        defer { timer.cancel() }
        return try await withTaskCancellationHandler(operation: {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                pending[id] = continuation
                Task { do { try await self.send(outgoing) } catch { self.complete(id, .failure(error)) } }
            }
        }, onCancel: { Task { await self.complete(id, .failure(CancellationError())) } })
    }
    private func complete(_ id: String, _ result: Result<RealtimeJSON.Envelope, Error>) { pending.removeValue(forKey: id)?.resume(with: result) }
    private func failPending(_ error: Error) { let values = pending.values; pending.removeAll(); for c in values { c.resume(throwing: error) } }
    private func connectLoop() async {
        var backoff = retryDelayMs
        while !stopped && !Task.isCancelled {
            state.emit(.connecting)
            let (end, reachedReady) = await runConnection()
            if stopped || Task.isCancelled { return }
            if !end.reconnectable { state.emit(.closed(end)); return }
            if reachedReady { backoff = retryDelayMs }
            state.emit(.reconnecting(delayMs: backoff, lastClose: end))
            do { try await sleepMilliseconds(backoff) } catch { return }
            backoff += min(backoff, maxReconnectDelayMs - backoff)
        }
    }
    private func runConnection() async -> (Close, Bool) {
        var reachedReady = false
        var heartbeat: Task<Void, Never>?, refresh: Task<Void, Never>?
        defer { heartbeat?.cancel(); refresh?.cancel(); active?.close(code: 1001); active = nil; ready = false; failPending(OperationError.unavailable) }
        do {
            let resume = resumeToken
            let credential: String
            if let resume { credential = resume } else {
                credential = try await withThrowingTaskGroup(of: String.self) { group in
                    group.addTask { try await self.ticketProvider() }
                    group.addTask { try await sleepMilliseconds(self.connectTimeoutMs); throw OperationError.timeout }
                    defer { group.cancelAll() }; return try await group.next()!
                }
            }
            guard !credential.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw WireError.malformed("empty realtime credential") }
            var request = URLRequest(url: endpoint); request.timeoutInterval = Double(connectTimeoutMs) / 1000
            request.setValue(String(PROTOCOL_VERSION), forHTTPHeaderField: Headers.PROTOCOL)
            request.setValue(credential, forHTTPHeaderField: resume == nil ? Headers.TICKET : Headers.RESUME)
            let socket = try await factory(request); active = socket
            try Task.checkCancellation()
            let first = try Self.decode(await socket.receive(timeoutMs: connectTimeoutMs))
            guard first.type == RealtimeType.HELLO else { throw WireError.malformed("expected realtime hello") }
            let hello: RealtimeJSON.Hello = try first.body()
            guard hello.heartbeatMs > 0, hello.idleTimeoutMs > 0, !hello.resumeToken.isEmpty else { throw WireError.malformed("invalid realtime hello") }
            resumeToken = hello.resumeToken; revision += 1; ready = true; reachedReady = true
            state.emit(.ready(hello, revision: revision))
            heartbeat = Task { while !Task.isCancelled {
                do { try await sleepMilliseconds(Int64(hello.heartbeatMs)); try await self.send(.of(RealtimeType.PING, body: RealtimeJSON.Ping(t: Int64(Date().timeIntervalSince1970 * 1000)))) }
                catch { if !Task.isCancelled { socket.close(code: 1001) }; return }
            } }
            refresh = Task {
                var delay: Int64 = Int64(Timing.RESUME_MAX_AGE_S) * 1000
                while !Task.isCancelled {
                    do {
                        try await sleepMilliseconds(delay)
                        let reply = try await self.request(.of(RealtimeType.RESUME_REFRESH, body: JSONValue.object([:])))
                        let ack: RealtimeJSON.ResumeRefreshAck = try reply.body()
                        guard !ack.resumeToken.isEmpty else { throw WireError.malformed("empty resume token") }
                        self.resumeToken = ack.resumeToken; delay = Int64(Timing.RESUME_MAX_AGE_S) * 1000
                    } catch { if Task.isCancelled { return }; delay = Int64(Timing.RESUME_CHECK_INTERVAL_S) * 1000 }
                }
            }
            while !Task.isCancelled {
                let next = try Self.decode(await socket.receive(timeoutMs: Int64(hello.heartbeatMs) + Int64(hello.idleTimeoutMs)))
                try await dispatch(next)
            }
            throw CancellationError()
        } catch {
            let end: Close
            if let code = active?.closeCode { end = Self.classify(code: code, reason: "realtime connection closed") }
            else if let api = error as? FarwingApiException {
                end = Close(code: nil, reason: api.error.code, reconnectable: api.httpStatus == nil || api.httpStatus == 429 || (api.httpStatus ?? 0) >= 500)
            } else if error is WireError { end = Self.classify(code: RealtimeClose.PROTOCOL_ERROR, reason: "invalid realtime message") }
            else {
                let tlsFailure = (error as? URLError).map { [.serverCertificateUntrusted, .serverCertificateHasBadDate, .serverCertificateHasUnknownRoot, .serverCertificateNotYetValid, .secureConnectionFailed].contains($0.code) } ?? false
                end = Close(code: nil, reason: tlsFailure ? "realtime TLS verification failed" : "realtime connection lost", reconnectable: !tlsFailure)
            }
            return (end, reachedReady)
        }
    }
    private func dispatch(_ message: RealtimeJSON.Envelope) async throws {
        switch message.type {
        case RealtimeType.PING: var pong = message; pong.type = RealtimeType.PONG; try await send(pong)
        case RealtimeType.PONG: break
        case RealtimeType.ACK, RealtimeType.ERROR:
            if let id = message.re, pending[id] != nil {
                if message.type == RealtimeType.ERROR {
                    let error = (try? message.body() as ErrorBody) ?? ErrorBody(code: ErrorCode.unknown.rawValue, message: "Invalid realtime error")
                    complete(id, .failure(FarwingApiException(nil, error)))
                } else { complete(id, .success(message)) }
            } else if !events.emit(message) { throw OperationError.overflow }
        default: if !events.emit(message) { throw OperationError.overflow }
        }
    }
    public nonisolated static func classify(code: Int, reason: String) -> Close {
        Close(code: code, reason: reason, reconnectable: ![RealtimeClose.NORMAL, RealtimeClose.SUPERSEDED, RealtimeClose.REVOKED, RealtimeClose.SESSION_ENDED, RealtimeClose.VERSION_UNSUPPORTED, RealtimeClose.INVALID_TICKET].contains(code))
    }
    public nonisolated static func decode(_ text: String) throws -> RealtimeJSON.Envelope {
        guard text.utf8.count <= Limits.MAX_WS_FRAME else { throw WireError.limit("realtime frame") }
        let value = try WireJson.decode(RealtimeJSON.Envelope.self, from: Data(text.utf8)); try validate(value); return value
    }
    public nonisolated static func encode(_ message: RealtimeJSON.Envelope) throws -> String {
        try validate(message); let bytes = try WireJson.encode(message)
        guard bytes.count <= Limits.MAX_WS_FRAME else { throw WireError.limit("realtime frame") }; return String(decoding: bytes, as: UTF8.self)
    }
    private nonisolated static func validate(_ message: RealtimeJSON.Envelope) throws {
        guard message.v == UInt32(PROTOCOL_VERSION), !message.type.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw WireError.malformed("realtime envelope") }
    }
}
