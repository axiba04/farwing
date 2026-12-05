import XCTest
@testable import Farwing

final class SessionRecoveryTests: XCTestCase {
    func testWaitingPriority() { let r = SessionRecovery(); XCTAssertEqual(r.waiting(link: false, answer: false, connected: false, disconnected: false, channels: false, videoPending: true), .signaling); XCTAssertEqual(r.waiting(link: true, answer: false, connected: false, disconnected: false, channels: false, videoPending: true), .answer); XCTAssertEqual(r.waiting(link: true, answer: true, connected: false, disconnected: true, channels: true, videoPending: true), .disconnected) }
    func testPlayingRequiresChannelsAndFirstFrame() { let r = SessionRecovery(); XCTAssertEqual(r.waiting(link: true, answer: true, connected: true, disconnected: false, channels: false, videoPending: true), .channels); XCTAssertEqual(r.waiting(link: true, answer: true, connected: true, disconnected: false, channels: true, videoPending: true), .video); XCTAssertNil(r.waiting(link: true, answer: true, connected: true, disconnected: false, channels: true, videoPending: false)) }
    func testSignalingTimeoutDoesNotLoop() { let r = SessionRecovery(); XCTAssertEqual(r.next(.signaling, inbound: false, canSwitchCodec: true, canRelay: true), .end); XCTAssertEqual(r.next(.answer, inbound: false, canSwitchCodec: true, canRelay: true), .end) }
    func testDecodeFailureTriesCodecBeforeRelay() { var r = SessionRecovery(); XCTAssertEqual(r.next(.video, inbound: true, canSwitchCodec: true, canRelay: true), .codec); r.started(.codec); XCTAssertEqual(r.next(.video, inbound: true, canSwitchCodec: true, canRelay: true), .relay) }
    func testNoPacketsTriesRelayBeforeCodec() { let r = SessionRecovery(); XCTAssertEqual(r.next(.video, inbound: false, canSwitchCodec: true, canRelay: true), .relay) }
    func testRecoveryIsBounded() { var r = SessionRecovery(); for action in [RecoveryAction.relay, .codec, .ice] { r.started(action) }; XCTAssertEqual(r.next(.video, inbound: false, canSwitchCodec: true, canRelay: true), .end) }
    func testSuccessfulPlayingResetsRecoveryBudget() { var r = SessionRecovery(); r.started(.ice); XCTAssertEqual(r.next(.ice, inbound: false, canSwitchCodec: false, canRelay: false), .end); r.playing(); XCTAssertEqual(r.next(.ice, inbound: false, canSwitchCodec: false, canRelay: false), .ice) }
    func testWaitDeadlinesMatchAndroid() { XCTAssertEqual(SessionWait.signaling.timeout, 45_000); XCTAssertEqual(SessionWait.disconnected.timeout, 5_000); XCTAssertEqual(SessionWait.channels.timeout, 12_000); XCTAssertEqual(SessionWait.video.timeout, 8_000) }
}
