import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

private final class TestChannel: PeerDataChannel, @unchecked Sendable {
    let label: String
    private let lock = NSRecursiveLock()
    private var open = true, buffer: Int64 = 0
    private var state: (@Sendable () -> Void)?, binary: (@Sendable (Data) -> Void)?
    private let reply: @Sendable (FppFrame) throws -> FppFrame?
    init(_ label: String,reply: @escaping @Sendable (FppFrame) throws -> FppFrame? = { _ in nil }) { self.label = label; self.reply = reply }
    var isOpen: Bool { lock.lock(); defer { lock.unlock() }; return open }
    var bufferedBytes: Int64 { lock.lock(); defer { lock.unlock() }; return buffer }
    func setBuffered(_ value: Int64) { lock.lock(); buffer = value; lock.unlock() }
    func send(_ bytes: Data) -> Bool {
        lock.lock(); let callback = binary, open = open; lock.unlock(); guard open else { return false }
        do { if let response = try reply(FppFrame.decode(bytes)) { for bytes in try response.encodeFragments() { callback?(bytes) } }; return true } catch { return false }
    }
    func observe(onState: @escaping @Sendable () -> Void,onBinary: @escaping @Sendable (Data) -> Void) { lock.lock(); state = onState; binary = onBinary; lock.unlock() }
    func inject(_ frame: FppFrame) throws { lock.lock(); let callback = binary; lock.unlock(); for data in try frame.encodeFragments() { callback?(data) } }
    func close() { lock.lock(); open = false; let callback = state; lock.unlock(); callback?() }
}

final class FppPeerTransportTests: XCTestCase {
    func testHelloRequestResponseAndFragmentedReply() async throws {
        let remote = Fpp.Hello.local(clientVersion: "host",features: [FppFeature.INPUT_TEXT:1])
        let control = TestChannel(FppChannels.CONTROL) { request in FppFrame(.hello,remote,flags: FppFlags.RESPONSE,requestId: request.requestId) }
        let data = Data(repeating: 1,count: 200_000)
        let session = TestChannel(FppChannels.SESSION) { request in FppFrame(type: request.type,flags: FppFlags.RESPONSE,requestId: request.requestId,body: data) }
        let peer = FppPeerTransport(clientVersion: "iOS",helloIntervalMs: 10)
        try await peer.attach(control); try await peer.attach(session)
        try await withTimeout(2000) { try await peer.awaitSession() }
        XCTAssertEqual(peer.hello.value!,remote)
        let response = try await peer.request(type: .file,message: Fpp.FileMessage(body: .list(.init())),timeoutMs: 1000)
        XCTAssertEqual(response,data); await peer.close(); XCTAssertFalse(control.isOpen); XCTAssertFalse(session.isOpen)
    }
    func testErrorResponseTimeoutAndClosedChannelReleaseRequests() async throws {
        let rejected = TestChannel(FppChannels.SESSION) { request in FppFrame(type: request.type,flags: FppFlags.RESPONSE | FppFlags.ERROR,requestId: request.requestId,body: Fpp.PeerError(code: "forbidden",reason: "denied").encode()) }
        let peer = FppPeerTransport(clientVersion: "iOS"); try await peer.attach(rejected)
        do { _ = try await peer.request(type: .clipboard,message: Fpp.ClipboardMessage(),timeoutMs: 1000); XCTFail("Rejection ignored") }
        catch { XCTAssertEqual(error as? PeerRequestException,PeerRequestException("forbidden",reason: "denied")) }
        await peer.close()
        let blocked = TestChannel(FppChannels.SESSION); blocked.setBuffered(10*1024*1024)
        let other = FppPeerTransport(clientVersion: "iOS"); try await other.attach(blocked)
        do { _ = try await withTimeout(2000) { try await other.request(type: .file,message: Fpp.FileMessage(),timeoutMs: 20) }; XCTFail("Request did not time out") }
        catch { XCTAssertEqual((error as? PeerRequestException)?.code,"timeout") }
        await other.close()
    }
    func testPushHandlerRegistrationAndRemoval() async throws {
        let channel = TestChannel(FppChannels.SESSION), peer = FppPeerTransport(clientVersion: "iOS"), received = AsyncQueue<FppFrame>(capacity: 1)
        try await peer.attach(channel)
        let token = try await peer.on(type: .cursor) { frame in try await received.send(frame) }
        let frame = FppFrame(.cursor,Fpp.CursorMessage())
        try channel.inject(frame); let result = try await received.next(timeoutMs: 1000); XCTAssertEqual(result,frame)
        await peer.removeHandler(type: .cursor,token: token); await peer.close()
    }
}
