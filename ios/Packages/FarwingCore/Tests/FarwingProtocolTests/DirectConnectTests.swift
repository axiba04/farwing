#if canImport(Network) && canImport(Security)
import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingNetwork

private final class DirectFixture: DirectByteConnection, @unchecked Sendable {
    let inbox = AsyncQueue<Data>(capacity: 20), output = EventStream<RealtimeJSON.Envelope>()
    func send(_ bytes: Data) throws { output.emit(try DirectFrames.decodeBody(Data(bytes.dropFirst(4)))) }
    func readExactly(_ count: Int,timeoutMs: Int) async throws -> Data { let bytes = try await inbox.next(timeoutMs: Int64(timeoutMs)); guard bytes.count == count else { throw WireError.malformed("fixture length") }; return bytes }
    func close() { output.finish(); Task { await inbox.close() } }
    func enqueue(_ message: RealtimeJSON.Envelope) async throws { let bytes = try DirectFrames.encode(message); try await inbox.send(Data(bytes.prefix(4))); try await inbox.send(Data(bytes.dropFirst(4))) }
}
final class DirectConnectTests: XCTestCase {
    func testLengthPrefixAndAuthenticatedDeviceKeyHandshake() async throws {
        let host = FarwingCrypto.DeviceKey.generate(), controller = FarwingCrypto.DeviceKey.generate(), ekm = Data(repeating: 9,count: 32), socket = DirectFixture()
        let hello = DirectJSON.DirectHello(deviceId: host.deviceId,publicKey: host.publicKey,proof: try host.sign(FarwingCrypto.directProofMessage(role: "host",ekm: ekm)))
        try await socket.enqueue(.of(DirectType.HELLO,body: hello)); try await socket.enqueue(.of(DirectType.AUTHORIZED,body: DirectJSON.DirectAuthorized(grants: [Caps.VIEW])))
        let sent = socket.output.stream(), client = DirectConnectClient(key: controller,name: "iPhone",version: "1")
        let connection = try await client.authenticate(connection: socket,ekm: ekm,authorization: .deviceKey(),expectedDeviceId: host.deviceId)
        XCTAssertEqual(connection.authorized.grants,[Caps.VIEW]); XCTAssertNil(connection.pakeKey)
        var iterator = sent.makeAsyncIterator(); let receivedFirst = await iterator.next(); let first = try XCTUnwrap(receivedFirst), body = try first.body(DirectJSON.DirectHello.self)
        XCTAssertTrue(FarwingCrypto.verify(publicKey: body.publicKey,message: FarwingCrypto.directProofMessage(role: "controller",ekm: ekm),signature: body.proof))
        let receivedSecond = await iterator.next(); let second = try XCTUnwrap(receivedSecond); XCTAssertEqual(try second.body(DirectJSON.DirectAuth.self).method,DirectMethod.TRUSTED)
        let frame = try DirectFrames.encode(.init(type: "hello")); let size = frame.prefix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) }; XCTAssertEqual(Int(size),frame.count-4)
        connection.close()
    }
    func testWrongHostProofRejectedBeforeAuthorization() async throws {
        let host = FarwingCrypto.DeviceKey.generate(), socket = DirectFixture(), controller = FarwingCrypto.DeviceKey.generate()
        let hello = DirectJSON.DirectHello(deviceId: host.deviceId,publicKey: host.publicKey,proof: try host.sign(Data()))
        try await socket.enqueue(.of(DirectType.HELLO,body: hello))
        do { _ = try await DirectConnectClient(key: controller,name: "iPhone",version: "1").authenticate(connection: socket,ekm: Data(repeating: 0,count: 32),authorization: .hostConfirmation); XCTFail("Invalid proof accepted") }
        catch { XCTAssertEqual((error as? FarwingApiException)?.error.code,"device_mismatch") }
    }
    func testAccessCodeHandshakeConfirmsTlsBoundSharedKey() async throws {
        let host = FarwingCrypto.DeviceKey.generate(), controller = FarwingCrypto.DeviceKey.generate(), ekm = Data(repeating: 4,count: 32), socket = DirectFixture()
        let sent = socket.output.stream()
        try await socket.enqueue(.of(DirectType.HELLO,body: DirectJSON.DirectHello(deviceId: host.deviceId,publicKey: host.publicKey,proof: try host.sign(FarwingCrypto.directProofMessage(role: "host",ekm: ekm)))))
        let server = Task<Data,Error> {
            do {
                var iterator = sent.makeAsyncIterator()
                _ = await iterator.next() // Controller HELLO.
                let received = await iterator.next(); let request = try XCTUnwrap(received).body(DirectJSON.DirectPake.self)
                XCTAssertEqual(request.kind,DirectPakeKind.ASSIST); XCTAssertEqual(request.messages.count,2)
                let states = [Spake2.start("482913"),Spake2.start("482913")]
                let messages = states.map { $0.encodedMessage() }
                let keys = try states.enumerated().map { try $0.element.finish(request.messages[$0.offset]) }
                try await socket.enqueue(.of(DirectType.PAKE,body: DirectJSON.DirectPake(kind: DirectPakeKind.ASSIST,messages: messages,confirm: keys.map { FarwingCrypto.directConfirm(key: $0,role: "host",ekm: ekm) })))
                let confirmation = await iterator.next(); let body = try XCTUnwrap(confirmation).body(DirectJSON.DirectConfirm.self)
                XCTAssertTrue(FarwingCrypto.directConfirmMatches(key: keys[0],role: "controller",ekm: ekm,received: body.confirm))
                try await socket.enqueue(.of(DirectType.AUTHORIZED,body: DirectJSON.DirectAuthorized(grants: [Caps.VIEW,Caps.CONTROL])))
                return keys[0]
            } catch { socket.close(); throw error }
        }
        defer { server.cancel(); socket.close() }
        let connection = try await DirectConnectClient(key: controller,name: "iPhone",version: "1").authenticate(connection: socket,ekm: ekm,authorization: .accessCode("482913"))
        let expected = try await server.value
        XCTAssertEqual(connection.pakeKey,expected); XCTAssertEqual(connection.authorized.grants,[Caps.VIEW,Caps.CONTROL])
    }
    func testHostConfirmationUsesEmptyPakeAndWaitsForAuthorization() async throws {
        let host = FarwingCrypto.DeviceKey.generate(), socket = DirectFixture(), ekm = Data(repeating: 5,count: 32)
        try await socket.enqueue(.of(DirectType.HELLO,body: DirectJSON.DirectHello(deviceId: host.deviceId,publicKey: host.publicKey,proof: try host.sign(FarwingCrypto.directProofMessage(role: "host",ekm: ekm)))))
        try await socket.enqueue(.of(DirectType.PAKE,body: DirectJSON.DirectPake(kind: DirectPakeKind.ASSIST,confirmation: true)))
        try await socket.enqueue(.of(DirectType.AUTHORIZED,body: DirectJSON.DirectAuthorized(grants: [Caps.VIEW])))
        let sent = socket.output.stream()
        let connection = try await DirectConnectClient(key: .generate(),name: "iPhone",version: "1").authenticate(connection: socket,ekm: ekm,authorization: .hostConfirmation)
        var iterator = sent.makeAsyncIterator(); _ = await iterator.next(); let received = await iterator.next()
        let request = try XCTUnwrap(received).body(DirectJSON.DirectPake.self)
        XCTAssertEqual(request.kind,DirectPakeKind.ASSIST); XCTAssertTrue(request.messages.isEmpty); XCTAssertNil(connection.pakeKey)
        connection.close()
    }
}
#endif
