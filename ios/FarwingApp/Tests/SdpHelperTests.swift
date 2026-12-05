import XCTest
import FarwingProtocol
@testable import Farwing

final class SdpHelperTests: XCTestCase {
    private let head = "v=0\r\na=fingerprint:sha-256 AA:BB\r\na=ice-ufrag:epoch1\r\n"
    private let video = "m=video 9 UDP/TLS/RTP/SAVPF 96 97 98 99 100\r\na=mid:1\r\na=rtpmap:96 H264/90000\r\na=fmtp:96 packetization-mode=1;profile-level-id=42e01f\r\na=rtpmap:97 rtx/90000\r\na=fmtp:97 apt=96\r\na=rtpmap:98 VP8/90000\r\na=rtpmap:99 AV1/90000\r\na=fmtp:99 profile=0;tier=0;level-idx=5\r\na=rtpmap:100 H264/90000\r\na=fmtp:100 packetization-mode=1;profile-level-id=640c1f\r\na=msid:stream video_3\r\n"
    func testFingerprintsSortedDeduplicated() { XCTAssertEqual(SdpHelper.fingerprints(head + "a=fingerprint:SHA-256 aa:bb\r\na=fingerprint:sha-256 00:11\r\n"), ["sha-256 00:11", "sha-256 aa:bb"]) }
    func testSessionAttributeDoesNotAcceptMediaOrDuplicates() { XCTAssertNil(SdpHelper.sessionAttribute(head + video + "a=x-farwing-identity:x\r\n", "x-farwing-identity")); XCTAssertNil(SdpHelper.sessionAttribute("a=x:one\na=x:two\nm=video\n", "x")) }
    func testInsertBeforeMediaPreservesLineEndings() throws { let result = try SdpHelper.insert(head + video, "a=x:test"); XCTAssertTrue(result.contains("a=x:test\r\nm=video")); XCTAssertThrowsError(try SdpHelper.insert(head, "a=x:bad\nvalue")) }
    func testSignedOfferBindsFingerprintsAttemptAndSession() throws {
        let key = FarwingCrypto.DeviceKey.generate(), signed = try SdpHelper.signed(head + video, key: key, sid: "sid", attempt: "attempt", pake: nil)
        let signature = try XCTUnwrap(SdpHelper.sessionAttribute(signed, "x-farwing-identity"))
        XCTAssertTrue(FarwingCrypto.verify(publicKey: key.publicKey, message: FarwingCrypto.dtlsIdentityMessage(sessionId: "sid", attemptId: "attempt", role: "controller", fingerprints: ["sha-256 aa:bb"]), signature: signature))
        XCTAssertThrowsError(try SdpHelper.signed(signed, key: key, sid: "sid", attempt: "attempt", pake: nil))
    }
    func testAnswerIdentityAndPakeBinding() throws {
        let key = FarwingCrypto.DeviceKey.generate(), pake = Data(repeating: 7, count: 32), prints = SdpHelper.fingerprints(head)
        var answer = try SdpHelper.insert(head + video, "a=x-farwing-identity:" + key.sign(FarwingCrypto.dtlsIdentityMessage(sessionId: "s", attemptId: "a", role: "host", fingerprints: prints)))
        answer = try SdpHelper.insert(answer, "a=x-farwing-pake:" + FarwingCrypto.pakeBinding(key: pake, sessionId: "s", role: "host", fingerprints: prints))
        XCTAssertNoThrow(try SdpHelper.verify(answer, publicKey: key.publicKey, sid: "s", attempt: "a", pake: pake))
        XCTAssertThrowsError(try SdpHelper.verify(answer, publicKey: key.publicKey, sid: "s", attempt: "wrong", pake: pake))
        XCTAssertThrowsError(try SdpHelper.verify(answer, publicKey: key.publicKey, sid: "s", attempt: "a", pake: Data(repeating: 8, count: 32)))
    }
    func testIdentityMustMatchDeviceId() throws { let key = FarwingCrypto.DeviceKey.generate(); XCTAssertNoThrow(try SdpHelper.verifyIdentity(deviceId: key.deviceId, publicKey: key.publicKey, expected: key.deviceId)); XCTAssertThrowsError(try SdpHelper.verifyIdentity(deviceId: key.deviceId, publicKey: key.publicKey, expected: "another")) }
    func testVideoFilterKeepsBaselineAndAssociatedRtx() throws { let result = try SdpHelper.filterVideoOffer(head + video, allowed: ["H264"]); XCTAssertTrue(result.contains("SAVPF 96 97\r\n")); XCTAssertFalse(result.contains("a=rtpmap:98")); XCTAssertFalse(result.contains("a=rtpmap:100")); XCTAssertThrowsError(try SdpHelper.filterVideoOffer(head + video, allowed: [])) }
    func testAv1LevelRemovalRetainsProfile() { let result = SdpHelper.withoutAv1Level(video); XCTAssertFalse(result.contains("level-idx")); XCTAssertTrue(result.contains("profile=0;tier=0")) }
    func testOpusStereoIsIdempotent() { let sdp = "m=audio 9 UDP/TLS/RTP/SAVPF 111\na=rtpmap:111 opus/48000/2\na=fmtp:111 minptime=10;stereo=0\na=ssrc:1 cname:a\n"; let result = SdpHelper.opusStereo(sdp); XCTAssertEqual(SdpHelper.opusStereo(result), result); XCTAssertTrue(result.contains("stereo=1;sprop-stereo=1")); XCTAssertTrue(SdpHelper.audioHasSsrc(result)) }
    func testVideoMidMapsHostTrack() { XCTAssertEqual(SdpHelper.videoTracks(head + video), ["1": 3]); XCTAssertEqual(SdpHelper.ufrag(head), "epoch1") }
    func testIceEpochAndRelayFilter() { let relay = RealtimeJSON.Candidate(candidate: "candidate:1 1 udp 1 1.2.3.4 9 typ relay raddr 0.0.0.0", usernameFragment: "epoch1"); XCTAssertTrue(SdpHelper.canTrickle(relay, localUfrag: "epoch1", relayOnly: true)); XCTAssertFalse(SdpHelper.canTrickle(relay, localUfrag: "epoch2", relayOnly: false)); XCTAssertFalse(SdpHelper.canTrickle(RealtimeJSON.Candidate(candidate: "candidate:1 typ host x"), localUfrag: nil, relayOnly: true)); XCTAssertEqual(IceNetwork.ALL, 3); XCTAssertEqual(IceNetwork.RELAY, 1) }
}
