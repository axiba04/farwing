import Foundation
import FarwingProtocol

/// The WebRTC application adapter must synchronize these synchronous channel operations.
public protocol PeerDataChannel: Sendable {
    var label: String { get }; var isOpen: Bool { get }; var bufferedBytes: Int64 { get }
    func send(_ bytes: Data) -> Bool
    func observe(onState: @escaping @Sendable () -> Void, onBinary: @escaping @Sendable (Data) -> Void)
    func close()
}
public struct PeerRequestException: Error, Equatable, Sendable {
    public let code: String, reason: String
    public init(_ code: String, reason: String = "") { self.code = code; self.reason = reason }
}
public protocol PeerMessages: Sendable {
    func send(type: FrameType, message: any ProtoMessage, channel: String) async throws
    func request(type: FrameType, message: any ProtoMessage, timeoutMs: Int64) async throws -> Data
    func respond(request: FppFrame, message: any ProtoMessage, channel: String) async throws
    func reject(request: FppFrame, code: String, reason: String, channel: String) async throws
    func nextId() async -> UInt32
    func on(type: FrameType, handler: @escaping @Sendable (FppFrame) async throws -> Void) async throws -> UUID
    func removeHandler(type: FrameType, token: UUID) async
}
public extension PeerMessages {
    func send(type: FrameType, message: any ProtoMessage) async throws { try await send(type: type, message: message, channel: FppChannels.SESSION) }
    func request(type: FrameType, message: any ProtoMessage) async throws -> Data { try await request(type: type, message: message, timeoutMs: 15_000) }
    func respond(request: FppFrame, message: any ProtoMessage) async throws { try await respond(request: request, message: message, channel: FppChannels.SESSION) }
    func reject(request: FppFrame, code: String, reason: String = "") async throws { try await reject(request: request, code: code, reason: reason, channel: FppChannels.SESSION) }
}
public actor FppPeerTransport: PeerMessages {
    public static let controllerFeatures: [String: UInt32] = Dictionary(uniqueKeysWithValues: [FppFeature.INPUT_TEXT,FppFeature.DISPLAY_CONFIG,FppFeature.DISPLAY_VIRTUAL,FppFeature.CURSOR_PARTICIPANTS,FppFeature.CLIPBOARD,FppFeature.FILES,FppFeature.ANNOTATION].map { ($0,1) })
    public nonisolated let hello = EventStream<Fpp.Hello?>(initial: nil)
    public nonisolated let failures = EventStream<PeerRequestException>()
    public nonisolated let openChannels = EventStream<Set<String>>(initial: [])
    private struct Key: Hashable { let channel: String, type: Int32, id: UInt32 }
    private struct Handler: Sendable { let token: UUID, call: @Sendable (FppFrame) async throws -> Void }
    private final class Lane: Sendable {
        let channel: any PeerDataChannel, reassembly = FppReassembly(), write = AsyncMutex()
        let inbox: AsyncStream<Data>, continuation: AsyncStream<Data>.Continuation
        init(_ channel: any PeerDataChannel) {
            self.channel = channel
            var continuation: AsyncStream<Data>.Continuation!
            inbox = AsyncStream(bufferingPolicy: .bufferingNewest(channel.label == FppChannels.BULK ? 1024 : 256)) { continuation = $0 }
            self.continuation = continuation
        }
    }
    private let localHello: Fpp.Hello, helloIntervalMs: Int64
    private var lanes: [String: Lane] = [:], pending: [Key: CheckedContinuation<FppFrame, Error>] = [:], handlers: [FrameType: Handler] = [:]
    private var readers: [Task<Void,Never>] = [], greeting: Task<Void,Never>?
    private var sequence: UInt32 = 0, closed = false
    public init(clientVersion: String, features: [String: UInt32] = controllerFeatures, helloIntervalMs: Int64 = 500) {
        precondition(helloIntervalMs > 0); localHello = .local(clientVersion: clientVersion, features: features); self.helloIntervalMs = helloIntervalMs
    }
    public func attach(_ channel: any PeerDataChannel) throws {
        guard FppChannels.ALL.contains(channel.label) else { throw WireError.malformed("data channel label") }
        guard !closed else { throw OperationError.closed }
        if lanes[channel.label] != nil { channel.close(); return }
        let lane = Lane(channel); lanes[channel.label] = lane
        readers.append(Task { for await data in lane.inbox {
            if Task.isCancelled { return }
            do { if let frame = try lane.reassembly.push(FppFrame.decode(data)) { try await self.receive(channel: channel.label, frame: frame) } }
            catch { self.failures.emit((error as? PeerRequestException) ?? PeerRequestException("invalid_frame")) }
        } })
        channel.observe(onState: { Task { await self.channelChanged(channel.label) } }, onBinary: { data in
            if data.count > FppFrame.maxFrame { channel.close(); self.failures.emit(PeerRequestException("inbox_limit")); return }
            if case .dropped = lane.continuation.yield(data) { channel.close(); self.failures.emit(PeerRequestException("inbox_limit")) }
        })
        channelChanged(channel.label)
    }
    private func channelChanged(_ label: String) {
        guard !closed, let lane = lanes[label] else { return }; var open = openChannels.value ?? []
        if lane.channel.isOpen {
            open.insert(label)
            if label == FppChannels.CONTROL && greeting == nil { greeting = Task { await greet() } }
        } else if open.remove(label) != nil {
            lane.reassembly.clear()
            for key in Array(pending.keys) where key.channel == label { complete(key,.failure(OperationError.closed)) }
            failures.emit(PeerRequestException("channel_closed"))
        }
        openChannels.emit(open)
    }
    public func nextId() -> UInt32 { repeat { sequence &+= 1 } while sequence == 0; return sequence }
    public func on(type: FrameType, handler: @escaping @Sendable (FppFrame) async throws -> Void) throws -> UUID {
        guard !closed, handlers[type] == nil else { throw OperationError.unavailable }; let token = UUID(); handlers[type] = Handler(token: token,call: handler); return token
    }
    public func removeHandler(type: FrameType, token: UUID) { if handlers[type]?.token == token { handlers.removeValue(forKey: type) } }
    public func send(type: FrameType, message: any ProtoMessage, channel: String = FppChannels.SESSION) async throws { try await write(channel, FppFrame(type: type.rawValue,body: message.encode())) }
    public func request(type: FrameType, message: any ProtoMessage, timeoutMs: Int64 = 15_000) async throws -> Data {
        let frame = FppFrame(type: type.rawValue,requestId: nextId(),body: message.encode())
        return try await exchange(channel: FppChannels.SESSION,frame: frame,timeoutMs: timeoutMs).body
    }
    private func exchange(channel: String, frame: FppFrame, timeoutMs: Int64, retries: Int = 1) async throws -> FppFrame {
        guard !closed, pending.count < 256 else { throw OperationError.unavailable }
        let key = Key(channel: channel,type: frame.type,id: frame.requestId)
        var sender: Task<Void,Never>?
        let timeout = Task { try? await sleepMilliseconds(timeoutMs * Int64(retries)); if !Task.isCancelled { self.complete(key,.failure(PeerRequestException(retries > 1 ? "hello_timeout" : "timeout"))) } }
        defer { sender?.cancel(); timeout.cancel() }
        return try await withTaskCancellationHandler(operation: {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                pending[key] = continuation
                sender = Task {
                    do {
                        for _ in 0..<retries {
                            try await self.write(channel,frame); try await sleepMilliseconds(timeoutMs)
                            if self.pending[key] == nil { return }
                        }
                        self.complete(key,.failure(PeerRequestException(retries > 1 ? "hello_timeout" : "timeout")))
                    } catch { self.complete(key,.failure(error)) }
                }
            }
        }, onCancel: { Task { await self.complete(key,.failure(CancellationError())) } })
    }
    private func complete(_ key: Key, _ result: Result<FppFrame,Error>) { pending.removeValue(forKey: key)?.resume(with: result) }
    public func respond(request: FppFrame, message: any ProtoMessage, channel: String = FppChannels.SESSION) async throws {
        guard request.requestId != 0, !request.isResponse else { return }
        try await write(channel,FppFrame(type: request.type,flags: FppFlags.RESPONSE,requestId: request.requestId,body: message.encode()))
    }
    public func reject(request: FppFrame, code: String, reason: String = "", channel: String = FppChannels.SESSION) async throws {
        guard request.requestId != 0, !request.isResponse else { return }
        try await write(channel,FppFrame(type: request.type,flags: FppFlags.RESPONSE | FppFlags.ERROR,requestId: request.requestId,body: Fpp.PeerError(code: code,reason: reason).encode()))
    }
    private func greet() async {
        do {
            let reply = try await exchange(channel: FppChannels.CONTROL,frame: FppFrame(.hello,localHello,requestId: nextId()),timeoutMs: helloIntervalMs,retries: 30)
            let remote = try Fpp.Hello.decode(reply.body); guard remote.compatible else { throw PeerRequestException("incompatible") }; hello.emit(remote)
        } catch { if !Task.isCancelled { failures.emit((error as? PeerRequestException) ?? PeerRequestException("hello_failed")) } }
    }
    private func receive(channel: String, frame: FppFrame) async throws {
        if frame.isResponse {
            let key = Key(channel: channel,type: frame.type,id: frame.requestId)
            if frame.isError { let error = try Fpp.PeerError.decode(frame.body); complete(key,.failure(PeerRequestException(error.code,reason: error.reason))); return }
            complete(key,.success(frame)); if frame.frameType != .session && frame.frameType != .audio { return }
        }
        if frame.isError { return }
        if frame.frameType == .hello && channel == FppChannels.CONTROL {
            let remote = try Fpp.Hello.decode(frame.body)
            guard remote.compatible else { try await reject(request: frame,code: "unsupported",reason: "incompatible",channel: channel); throw PeerRequestException("incompatible") }
            try await respond(request: frame,message: localHello,channel: channel); return
        }
        if let type = frame.frameType, let handler = handlers[type] { try await handler.call(frame) }
        else { try await reject(request: frame,code: "unsupported",channel: channel) }
    }
    private func write(_ label: String, _ frame: FppFrame) async throws {
        guard !closed, let lane = lanes[label] else { throw OperationError.unavailable }
        let highWater = label == FppChannels.BULK ? 768*1024 : label == FppChannels.SESSION ? 1024*1024 : 128*1024
        let deadline = ContinuousClock.now.advanced(by: .seconds(15))
        try await lane.write.withLock {
            for part in try frame.encodeFragments() {
                while lane.channel.isOpen && lane.channel.bufferedBytes > Int64(highWater-part.count) {
                    guard ContinuousClock.now < deadline else { throw OperationError.timeout }; try await sleepMilliseconds(5)
                }
                try Task.checkCancellation()
                guard ContinuousClock.now < deadline, lane.channel.isOpen, lane.channel.send(part) else { throw OperationError.unavailable }
            }
        }
    }
    public func awaitSession() async throws {
        for await value in hello.stream() { if value != nil { break }; try Task.checkCancellation() }
        for await value in openChannels.stream() { if value.contains(FppChannels.SESSION) { return }; try Task.checkCancellation() }
        throw OperationError.closed
    }
    public func close() {
        guard !closed else { return }; closed = true; greeting?.cancel(); readers.forEach { $0.cancel() }
        for key in Array(pending.keys) { complete(key,.failure(OperationError.closed)) }
        for lane in lanes.values { lane.continuation.finish(); lane.reassembly.clear(); lane.channel.close() }; lanes.removeAll(); handlers.removeAll()
        hello.emit(nil); openChannels.emit([]); hello.finish(); openChannels.finish(); failures.finish()
    }
}
