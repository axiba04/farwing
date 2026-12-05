import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

actor TestPeer: PeerMessages {
    typealias Request = @Sendable (FrameType,Data) async throws -> Data
    typealias Sent = @Sendable (FppFrame,String) async throws -> Void
    private var sequence: UInt32 = 0
    private var handlers: [FrameType:(UUID,@Sendable (FppFrame) async throws -> Void)] = [:]
    private var recorded: [FppFrame] = []
    private var behavior: Request?, sent: Sent?
    func setRequest(_ value: @escaping Request) { behavior = value }
    func setSent(_ value: @escaping Sent) { sent = value }
    func frames() -> [FppFrame] { recorded }
    func clear() { recorded.removeAll() }
    func nextId() -> UInt32 { sequence += 1; return sequence }
    func send(type: FrameType,message: any ProtoMessage,channel: String) async throws {
        let frame = FppFrame(type: type.rawValue,body: message.encode()); recorded.append(frame); try await sent?(frame,channel)
    }
    func request(type: FrameType,message: any ProtoMessage,timeoutMs: Int64) async throws -> Data {
        let bytes = message.encode(); recorded.append(.init(type: type.rawValue,requestId: nextId(),body: bytes)); try Task.checkCancellation()
        if let behavior { return try await behavior(type,bytes) }; return Data()
    }
    func respond(request: FppFrame,message: any ProtoMessage,channel: String) { recorded.append(.init(type: request.type,flags: FppFlags.RESPONSE,requestId: request.requestId,body: message.encode())) }
    func reject(request: FppFrame,code: String,reason: String,channel: String) { recorded.append(.init(type: request.type,flags: FppFlags.RESPONSE | FppFlags.ERROR,requestId: request.requestId,body: Fpp.PeerError(code: code,reason: reason).encode())) }
    func on(type: FrameType,handler: @escaping @Sendable (FppFrame) async throws -> Void) throws -> UUID {
        guard handlers[type] == nil else { throw OperationError.unavailable }; let token = UUID(); handlers[type] = (token,handler); return token
    }
    func removeHandler(type: FrameType,token: UUID) { if handlers[type]?.0 == token { handlers.removeValue(forKey: type) } }
    func push<M: ProtoMessage>(_ type: FrameType,_ message: M,requestId: UInt32 = 0) async throws { try await handlers[type]?.1(FppFrame(type,message,requestId: requestId)) }
}
actor InputRecorder: RemoteInputSink {
    private var frames: [FppFrame] = []
    func send(type: FrameType,body: Data) { frames.append(.init(type: type.rawValue,body: body)) }
    func all() -> [FppFrame] { frames }
    func input() throws -> [Fpp.InputKind] { try frames.filter { $0.frameType == .input }.compactMap { try Fpp.InputMessage.decode($0.body).kind } }
    func clear() { frames.removeAll() }
}
