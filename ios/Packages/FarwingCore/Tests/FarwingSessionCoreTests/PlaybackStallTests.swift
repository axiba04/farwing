import XCTest
@testable import FarwingSessionCore

final class PlaybackStallTests: XCTestCase {
    func testStaticDesktopBackgroundAndDecodeStallRecovery() {
        var detector = PlaybackStallDetector()
        for i in 0...10 { XCTAssertNil(detector.sample(nowMs: Int64(i*500),enabled: true,counters: .init(packets: 0,decoded: 0,rendered: 0))) }
        detector.reset()
        for i in 0...6 { XCTAssertNil(detector.sample(nowMs: Int64(i*500),enabled: true,counters: .init(packets: Int64(i*5),decoded: 0,rendered: 0))) }
        XCTAssertEqual(detector.sample(nowMs: 3500,enabled: true,counters: .init(packets: 35,decoded: 0,rendered: 0)),.decodeStall)
        XCTAssertNil(detector.sample(nowMs: 4000,enabled: true,counters: .init(packets: 40,decoded: 1,rendered: 1)))
        XCTAssertNil(detector.sample(nowMs: 8000,enabled: false,counters: .init(packets: 100,decoded: 1,rendered: 1)))
        XCTAssertFalse(shouldMonitorPlayback(playing: true,pip: true,resumed: true,hasVideo: true,rendered: true,surfaceReady: true,switching: false))
    }
    func testRenderStallAndSurfaceGenerationGate() {
        var detector = PlaybackStallDetector()
        for i in 0...6 { XCTAssertNil(detector.sample(nowMs: Int64(i*500),enabled: true,counters: .init(packets: Int64(i*5),decoded: Int64(i),rendered: 0))) }
        XCTAssertEqual(detector.sample(nowMs: 3500,enabled: true,counters: .init(packets: 35,decoded: 7,rendered: 0)),.renderStall)
        XCTAssertNil(detector.sample(nowMs: 4000,enabled: true,counters: .init(packets: 40,decoded: 8,rendered: 1)))
        var gate = FirstFrameGate(); let first = gate.bind(); gate.surface(available: true); let epoch = gate.surfaceEpoch
        XCTAssertTrue(gate.rendered(token: first,surface: epoch)); XCTAssertFalse(gate.rendered(token: first,surface: epoch))
        _ = gate.bind(); gate.surface(available: true); XCTAssertFalse(gate.rendered(token: first,surface: epoch))
    }
}
