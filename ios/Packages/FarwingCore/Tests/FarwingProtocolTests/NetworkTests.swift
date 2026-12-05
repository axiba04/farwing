import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingNetwork

private actor MockHTTP: HttpTransport {
    private var replies: [HttpReply], requests: [URLRequest] = []
    init(_ replies: [HttpReply]) { self.replies = replies }
    func perform(_ request: URLRequest) throws -> HttpReply { requests.append(request); guard !replies.isEmpty else { throw OperationError.unavailable }; return replies.removeFirst() }
    func captured() -> [URLRequest] { requests }
}
private final class MockRealtimeSocket: RealtimeSocket, @unchecked Sendable {
    let queue = AsyncQueue<String>(capacity: 64)
    let output = EventStream<RealtimeJSON.Envelope>()
    private let lock = NSLock(); private var code: Int?
    var closeCode: Int? { lock.lock(); defer { lock.unlock() }; return code }
    func close(code: Int) { lock.lock(); self.code = code; lock.unlock(); Task { await queue.close() } }
    func receive(timeoutMs: Int64) async throws -> String { try await queue.next(timeoutMs: timeoutMs) }
    func send(_ text: String) async throws {
        let message = try RealtimeClient.decode(text); output.emit(message)
        if let id = message.id { try await queue.send(RealtimeClient.encode(.init(type: RealtimeType.ACK,re: id,data: .object(["ok":.bool(true)])))) }
    }
}

final class NetworkTests: XCTestCase {
    func testRestSignedMethodCanonicalTargetBodyAndBearer() async throws {
        let key = FarwingCrypto.DeviceKey.generate(), http = MockHTTP([.init(status: 200,bytes: Data("{}".utf8))])
        let client = try FarwingApiClient(origin: URL(string: "https://example.test/prefix/")!,key: key,transport: http,bearerToken: { "token" },nowMs: { 123 })
        let _: API.Empty = try await client.json("POST",ApiPath.DEVICES,bytes: Data("{}".utf8),parts: ["设备 /?"],query: [("q","x y")])
        let requests = await http.captured(), request = try XCTUnwrap(requests.first), url = try XCTUnwrap(request.url)
        let parts = try XCTUnwrap(URLComponents(url: url,resolvingAgainstBaseURL: false))
        XCTAssertEqual(parts.percentEncodedPath,"/prefix/api/v2/devices/%E8%AE%BE%E5%A4%87%20%2F%3F"); XCTAssertEqual(parts.percentEncodedQuery,"q=x%20y")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"),"Bearer token"); XCTAssertEqual(request.value(forHTTPHeaderField: Headers.PROTOCOL),"3")
        let timestamp = try XCTUnwrap(request.value(forHTTPHeaderField: Headers.TIMESTAMP).flatMap(Int64.init))
        let signature = try XCTUnwrap(request.value(forHTTPHeaderField: Headers.SIGNATURE))
        XCTAssertTrue(FarwingCrypto.verify(publicKey: key.publicKey,message: FarwingCrypto.requestMessage(method: "POST",pathAndQuery: parts.percentEncodedPath+"?q=x%20y",timestampMs: timestamp,body: Data("{}".utf8)),signature: signature))
        XCTAssertEqual(request.value(forHTTPHeaderField: Headers.DEVICE_ID),key.deviceId)
    }
    func testClockSkewRetriesOnceWithFreshSignature() async throws {
        let info = API.ServerInfo(protocol: .init(name: "farwing",min: 3,max: 3),server: .init(name: "server",version: "1"),timeMs: 1_000_000)
        let http = MockHTTP([.init(status: 401,bytes: Data(#"{"error":{"code":"device_unauthorized","message":"clock"}}"#.utf8)),.init(status: 200,bytes: try WireJson.encode(info)),.init(status: 200,bytes: Data("{}".utf8))])
        let client = try FarwingApiClient(origin: URL(string: "https://example.test")!,key: .generate(),transport: http,bearerToken: { "token" },nowMs: { 100 })
        _ = try await client.deleteDevice(id: "id")
        let requests = await http.captured(); XCTAssertEqual(requests.count,3)
        XCTAssertEqual(requests[1].url?.path,ApiPath.SERVER); XCTAssertNil(requests[1].value(forHTTPHeaderField: Headers.SIGNATURE))
        XCTAssertEqual(requests[2].value(forHTTPHeaderField: Headers.TIMESTAMP),"1000000")
        XCTAssertNotEqual(requests[0].value(forHTTPHeaderField: Headers.SIGNATURE),requests[2].value(forHTTPHeaderField: Headers.SIGNATURE))
    }
    func testLanSignatureNonceUnknownFieldsAndWakePacket() throws {
        let key = FarwingCrypto.DeviceKey.generate()
        var announce = DirectJSON.LanAnnounce(deviceId: key.deviceId,name: "host",publicKey: key.publicKey,port: 28890,nonce: "nonce")
        announce.sig = try key.sign(FarwingCrypto.lanAnnounceSigningBytes(announce))
        let bytes = try WireJson.encode(announce,encodeDefaults: true)
        XCTAssertEqual(LanDiscoveryClient.verify(bytes,expectedNonce: "nonce"),announce)
        XCTAssertNil(LanDiscoveryClient.verify(bytes,expectedNonce: "other"))
        guard case .object(var fields) = try WireJson.decode(JSONValue.self,from: bytes) else { return XCTFail("object") }
        fields["unknown"] = .object(["z":.number("1"),"a":.bool(true)])
        XCTAssertNil(LanDiscoveryClient.verify(try WireJson.encode(JSONValue.object(fields)),expectedNonce: "nonce"))
        fields["sig"] = .string(try key.sign(FarwingCrypto.lanAnnounceSigningBytes(fields)))
        XCTAssertNotNil(LanDiscoveryClient.verify(try WireJson.encode(JSONValue.object(fields)),expectedNonce: "nonce"))
        let packet = try WolSender.magicPacket("01:23:45:67:89:ab"); XCTAssertEqual(packet.count,102); XCTAssertEqual(packet.prefix(6),Data(repeating: 255,count: 6))
        XCTAssertEqual(packet.subdata(in: 6..<12),Data([1,0x23,0x45,0x67,0x89,0xab]))
        XCTAssertEqual(try WolSender.subnetBroadcast(ip: "192.168.2.5",mask: "255.255.255.0"),"192.168.2.255")
        XCTAssertThrowsError(try WolSender.magicPacket("01:23:45")); XCTAssertThrowsError(try WolSender.subnetBroadcast(ip: "1.2.3.4",mask: "255.0.255.0"))
    }
    func testRealtimeHandshakeRequestCorrelationAndTerminalClose() async throws {
        let socket = MockRealtimeSocket(), hello = RealtimeJSON.Hello(resumeToken: "resume",heartbeatMs: 20_000,idleTimeoutMs: 60_000)
        try await socket.queue.send(RealtimeClient.encode(.of(RealtimeType.HELLO,body: hello)))
        let requests = EventStream<URLRequest>(), observed = requests.stream()
        let client = try RealtimeClient(endpoint: URL(string: "https://example.test/api/v2/ws")!,ticketProvider: { "ticket" },socketFactory: { request in requests.emit(request); return socket })
        let states = client.state.stream(); try await client.start()
        let ready = try await withTimeout(2000) { for await state in states { if case .ready(let value,_) = state { return value } }; throw OperationError.closed }
        XCTAssertEqual(ready,hello)
        let request = try await withTimeout(2000) { for await request in observed { return request }; throw OperationError.closed }
        XCTAssertEqual(request.url?.scheme,"wss"); XCTAssertEqual(request.value(forHTTPHeaderField: Headers.TICKET),"ticket")
        let reply = try await client.request(.init(type: RealtimeType.PING),timeoutMs: 1000); XCTAssertEqual(reply.type,RealtimeType.ACK)
        await client.close(); XCTAssertEqual(socket.closeCode,RealtimeClose.NORMAL)
        XCTAssertFalse(RealtimeClient.classify(code: RealtimeClose.REVOKED,reason: "revoked").reconnectable)
        XCTAssertTrue(RealtimeClient.classify(code: RealtimeClose.RATE_LIMITED,reason: "busy").reconnectable)
        XCTAssertThrowsError(try RealtimeClient.decode(#"{"v":2,"type":"hello"}"#))
    }
    #if canImport(Security)
    func testTlsTrustRejectsInvalidPinAndNonCaPem() {
        XCTAssertThrowsError(try PinnedTlsTrust(.certificatePin(host: "host",sha256: "00")))
        XCTAssertThrowsError(try PinnedTlsTrust(.customCA(pem: "not a certificate")))
        XCTAssertNoThrow(try PinnedTlsTrust(.certificatePin(host: "host",sha256: String(repeating: "aa",count: 32))))
    }
    #endif
}
