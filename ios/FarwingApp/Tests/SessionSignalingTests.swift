import XCTest
import Foundation
import FarwingProtocol
import FarwingNetwork
@testable import Farwing

private final class FakeDirectLink: DirectSignalingLink, @unchecked Sendable {
    let incoming = AsyncQueue<RealtimeJSON.Envelope>(capacity: 8), outgoing = AsyncQueue<RealtimeJSON.Envelope>(capacity: 8)
    func send(_ envelope: RealtimeJSON.Envelope) async throws { try await outgoing.send(envelope) }
    func receive() async throws -> RealtimeJSON.Envelope { try await incoming.next() }
    func close() { Task { await incoming.close(); await outgoing.close() } }
}
final class SessionSignalingTests: XCTestCase {
    func testDirectRequestCorrelatesAck() async throws {
        let link = FakeDirectLink(), signaling = DirectSessionSignaling(link); try await signaling.connect()
        let request = Task { try await signaling.request(RealtimeJSON.Envelope(type: RealtimeType.SESSION_START)) }
        let outgoing = try await link.outgoing.next(timeoutMs: 1_000)
        XCTAssertNotNil(outgoing.id)
        try await link.incoming.send(RealtimeJSON.Envelope(type: RealtimeType.ACK, re: outgoing.id))
        let reply = try await request.value; XCTAssertEqual(reply.type, RealtimeType.ACK); await signaling.close()
    }
    func testMalformedErrorCompletesRequestInsteadOfLosingContinuation() async throws {
        let link = FakeDirectLink(), signaling = DirectSessionSignaling(link); try await signaling.connect()
        let request = Task { try await signaling.request(RealtimeJSON.Envelope(type: RealtimeType.SESSION_START)) }
        let outgoing = try await link.outgoing.next(timeoutMs: 1_000)
        try await link.incoming.send(RealtimeJSON.Envelope(type: RealtimeType.ERROR, re: outgoing.id, data: .string("not an error body")))
        do { _ = try await withTimeout(1_000) { try await request.value }; XCTFail("Expected decode failure") } catch { XCTAssertFalse(error as? OperationError == .timeout) }
        await signaling.close()
    }
    func testCloseFailsOutstandingRequest() async throws {
        let link = FakeDirectLink(), signaling = DirectSessionSignaling(link); try await signaling.connect()
        let request = Task { try await signaling.request(RealtimeJSON.Envelope(type: RealtimeType.SESSION_START)) }
        _ = try await link.outgoing.next(timeoutMs: 1_000); await signaling.close()
        do { _ = try await request.value; XCTFail("Expected closed request") } catch { XCTAssertEqual(error as? OperationError, .closed) }
    }
    func testCancellationFailsOutstandingRequest() async throws {
        let link = FakeDirectLink(), signaling = DirectSessionSignaling(link); try await signaling.connect()
        let request = Task { try await signaling.request(RealtimeJSON.Envelope(type: RealtimeType.SESSION_START)) }
        _ = try await link.outgoing.next(timeoutMs: 1_000); request.cancel()
        do { _ = try await request.value; XCTFail("Expected cancellation") } catch { XCTAssertTrue(error is CancellationError) }; await signaling.close()
    }
    func testTrustedOrConfirmedAssistDoesNotRequirePake() throws {
        XCTAssertNil(try SessionConnectors.assistKey(API.AssistPending(requestId: "id", mode: .password, trusted: true), states: []))
        XCTAssertNil(try SessionConnectors.assistKey(API.AssistPending(requestId: "id", mode: .confirmation), states: []))
    }
    func testAssistRequiresHostKeyConfirmation() throws {
        let client = Spake2.start("secret"), host = Spake2.start("secret"), key = try host.finish(client.encodedMessage())
        let pending = API.AssistPending(requestId: "id", mode: .password, pake: [host.encodedMessage()], keyConfirm: [Spake2.keyConfirm(key: key, role: "host", requestId: "id")])
        XCTAssertEqual(try SessionConnectors.assistKey(pending, states: [client]), key)
    }
    func testAssistRejectsWrongConfirmationAndMissingCode() {
        let pending = API.AssistPending(requestId: "id", mode: .password, pake: [Spake2.start("secret").encodedMessage()], keyConfirm: ["wrong"])
        XCTAssertThrowsError(try SessionConnectors.assistKey(pending, states: [Spake2.start("secret")]))
        XCTAssertThrowsError(try SessionConnectors.assistKey(pending, states: []))
    }
    func testWebSocketEndpointKeepsServerPrefix() throws {
        let connection = try ServerConnection(ServerConfiguration(address: "https://example.com/farwing", mode: .system), key: .generate(), credentials: Credentials())
        XCTAssertEqual(try connection.websocket().absoluteString, "https://example.com/farwing/api/v2/ws")
    }
}
