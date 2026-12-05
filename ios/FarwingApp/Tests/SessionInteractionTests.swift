import XCTest
import Foundation
import FarwingProtocol
import FarwingSessionCore
@testable import Farwing

final class SessionInteractionTests: XCTestCase {
    func testDualMovementWaitsBelowThreshold() {
        XCTAssertEqual(dualTouchIntent(spanChange: 5, movement: 7, zoomed: false, enabled: true), .pending)
    }
    func testThreeFingerTapUsesMovementRatherThanFingerSeparation() {
        XCTAssertEqual(threeFingerAction(delta: .zero, cancelled: false), .keyboard)
        XCTAssertEqual(threeFingerAction(delta: CGSize(width: 3, height: 2), cancelled: false), .keyboard)
    }
    func testThreeFingerScreenSwipeRequiresHorizontalMovement() {
        XCTAssertEqual(threeFingerAction(delta: CGSize(width: 70, height: 5), cancelled: false), .nextScreen)
        XCTAssertEqual(threeFingerAction(delta: CGSize(width: -70, height: 5), cancelled: false), .previousScreen)
        XCTAssertEqual(threeFingerAction(delta: CGSize(width: 5, height: 70), cancelled: false), .none)
        XCTAssertEqual(threeFingerAction(delta: .zero, cancelled: true), .none)
    }
    func testZoomedParallelMovementPans() {
        XCTAssertEqual(dualTouchIntent(spanChange: 2, movement: 20, zoomed: true, enabled: true), .pan)
    }
    func testUnzoomedParallelMovementScrollsRemote() {
        XCTAssertEqual(dualTouchIntent(spanChange: 2, movement: 20, zoomed: false, enabled: true), .remote)
    }
    func testPinchRequiresEnabledAndDominantSpanChange() {
        XCTAssertEqual(dualTouchIntent(spanChange: -30, movement: 10, zoomed: false, enabled: true), .pinch)
        XCTAssertEqual(dualTouchIntent(spanChange: 30, movement: 20, zoomed: true, enabled: false), .remote)
        XCTAssertEqual(dualTouchIntent(spanChange: 12, movement: 20, zoomed: true, enabled: true), .pan)
    }
    func testZoomCapsuleThresholdAndNonFiniteValues() {
        XCTAssertFalse(zoomCapsuleVisible(1)); XCTAssertFalse(zoomCapsuleVisible(1.01))
        XCTAssertTrue(zoomCapsuleVisible(1.02)); XCTAssertFalse(zoomCapsuleVisible(.nan)); XCTAssertFalse(zoomCapsuleVisible(.infinity))
    }
    func testZoomCapsuleUsesStableDecimalAndResetLabel() {
        XCTAssertEqual(zoomCapsuleLabel(1.8), "1.8× · 复位")
        XCTAssertEqual(zoomCapsuleLabel(4), "4.0× · 复位")
    }
    func testPcVariantRespectsWidthAndOrientation() {
        XCTAssertEqual(pcKeyboardVariant(width: 390, height: 844, tablet: false), .compact)
        XCTAssertEqual(pcKeyboardVariant(width: 559, height: 390, tablet: false), .compact)
        XCTAssertEqual(pcKeyboardVariant(width: 560, height: 390, tablet: false), .landscape)
        XCTAssertEqual(pcKeyboardVariant(width: 719, height: 1024, tablet: true), .compact)
        XCTAssertEqual(pcKeyboardVariant(width: 720, height: 1024, tablet: true), .tablet)
    }
    func testPcLayoutsHaveTwoCompletePages() {
        XCTAssertEqual(PcKeyboard.pages(.compact).map { $0.rows.count }, [4, 5])
        XCTAssertEqual(PcKeyboard.pages(.landscape).map { $0.rows.count }, [5, 5])
        XCTAssertEqual(PcKeyboard.pages(.tablet).map { $0.rows.count }, [6, 5])
    }
    func testTabletNumpadHasEveryKeyAndNoDuplicateUsage() {
        let keys = PcKeyboard.pages(.tablet)[1].rows.flatMap { $0 }.map(\.usage)
        XCTAssertEqual(Set(keys).count, keys.count)
        XCTAssertTrue(Set(0x53...0x63).isSubset(of: Set(keys)))
        XCTAssertTrue(keys.contains(0x67)); XCTAssertTrue(keys.contains(0x65))
    }
    func testDesktopVariantsCoverAnsiAndFunctionKeys() {
        let ansi = Set(Array(4...0x31) + Array(0x33...0x39))
        for variant in [PcKeyboardVariant.landscape, .tablet] {
            let keys = Set(PcKeyboard.pages(variant).flatMap(\.rows).flatMap { $0 }.map(\.usage))
            XCTAssertTrue(ansi.isSubset(of: keys))
            XCTAssertTrue(Set(0x3a...0x45).isSubset(of: keys))
        }
        XCTAssertTrue(PcKeyboard.pages(.tablet)[0].rows.flatMap { $0 }.contains { $0.usage == 0xe5 })
    }
    func testTabletModifiersIncludeRightAltAndCtrl() {
        XCTAssertEqual(PcKeyboard.modifiers(.tablet).map(\.usage), [0xe0, 0xe1, 0xe2, 0xe3, 0xe6, 0xe4])
        XCTAssertEqual(PcKeyboard.modifiers(.compact).map(\.usage), [0xe0, 0xe1, 0xe2, 0xe3])
    }
    func testLegacyHidAsciiUsesCorrectShiftAndUsage() {
        XCTAssertEqual(legacyHidText("aA0!"), [.init(key: 4, shift: false), .init(key: 4, shift: true), .init(key: 0x27, shift: false), .init(key: 0x1e, shift: true)])
        XCTAssertEqual(HidKeyMap.keyboard(0xe4), 0x000700e4)
    }
    func testLegacyHidNormalizesCrLfAndTab() {
        XCTAssertEqual(legacyHidText("\r\n\t "), [.init(key: 0x28, shift: false), .init(key: 0x2b, shift: false), .init(key: 0x2c, shift: false)])
    }
    func testLegacyHidPunctuationAndUnicodeFallback() {
        XCTAssertEqual(legacyHidText("[]{}"), [.init(key: 0x2f, shift: false), .init(key: 0x30, shift: false), .init(key: 0x2f, shift: true), .init(key: 0x30, shift: true)])
        XCTAssertNil(legacyHidText("中文")); XCTAssertNil(legacyHidText("🙂")); XCTAssertNil(legacyHidText("\u{7f}"))
    }
    func testRemoteEntryUsesAuthoritativeWirePath() {
        XCTAssertEqual(remoteEntryPath(Fpp.FileEntry(name: "x", path: "C:\\actual\\x"), directory: "elsewhere"), "C:\\actual\\x")
    }
    func testRemoteEntryPreservesPosixRootAndWindowsSeparators() {
        let entry = Fpp.FileEntry(name: "x")
        XCTAssertEqual(remoteEntryPath(entry, directory: "/"), "/x")
        XCTAssertEqual(remoteEntryPath(entry, directory: "/home"), "/home/x")
        XCTAssertEqual(remoteEntryPath(entry, directory: "C:\\"), "C:\\x")
        XCTAssertEqual(remoteEntryPath(entry, directory: "C:/"), "C:/x")
        XCTAssertEqual(remoteEntryPath(entry, directory: ""), "x")
    }
    func testRemoteEntryPreservesUncPrefix() {
        XCTAssertEqual(remoteEntryPath(Fpp.FileEntry(name: "x"), directory: "\\\\host\\share"), "\\\\host\\share\\x")
    }
    func testTransferStartupFailureIsRetryable() {
        var item = SessionTransferItem(id: UUID(), name: "x")
        XCTAssertEqual(item.state, .running)
        item.preparing = false; item.publishingError = "传输未能启动，请重试"
        XCTAssertEqual(item.state, .failed)
        item.progress = TransferProgress(id: 2, direction: .download, name: "x", state: .paused)
        XCTAssertEqual(item.state, .paused)
    }
    func testDownloadsListIncludesNestedCompletedTransfersOnly() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = root.appendingPathComponent("下载-123/folder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data([1, 2, 3]).write(to: folder.appendingPathComponent("ready.txt"))
        try Data([1]).write(to: folder.appendingPathComponent("partial.farwing-part"))
        try Data([1]).write(to: folder.appendingPathComponent(".hidden"))
        let files = try receivedFiles(in: root)
        XCTAssertEqual(files.map(\.name), ["下载-123/folder/ready.txt"])
        XCTAssertEqual(files.first?.size, 3)
    }
    func testDownloadsListDoesNotFollowSymbolicLinks() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("source", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        try Data([1]).write(to: source.appendingPathComponent("one.txt"))
        try FileManager.default.createSymbolicLink(at: root.appendingPathComponent("alias"), withDestinationURL: source)
        let files = try receivedFiles(in: root)
        XCTAssertEqual(files.map(\.name), ["source/one.txt"])
    }
}

private actor SessionInputRecorder: RemoteInputSink {
    private var kinds: [Fpp.InputKind] = []
    func send(type: FrameType, body: Data) async throws {
        if type == .input, let kind = try Fpp.InputMessage.decode(body).kind { kinds.append(kind) }
    }
    func keyEvents() -> [Fpp.Key] {
        kinds.compactMap { if case .key(let event) = $0 { return event }; return nil }
    }
}

final class SessionInputQueueTests: XCTestCase {
    @MainActor func testKeyDownAndUpKeepEnqueueOrder() async throws {
        let sink = SessionInputRecorder(), input = RemoteInputEngine(sink: sink), queue = SessionInputQueue(input)
        queue.send { try await $0.setControl(true) }
        queue.send { try await $0.key(owner: "test", usage: 0x70004, down: true) }
        queue.send { try await $0.key(owner: "test", usage: 0x70004, down: false) }
        await queue.drain()
        let keys = await sink.keyEvents()
        XCTAssertEqual(keys.map(\.down), [true, false]); XCTAssertEqual(keys.map(\.usage), [0x70004, 0x70004])
        await input.close()
    }
    @MainActor func testReleaseFlushesHeldKey() async throws {
        let sink = SessionInputRecorder(), input = RemoteInputEngine(sink: sink), queue = SessionInputQueue(input)
        queue.send { try await $0.setControl(true) }
        queue.send { try await $0.key(owner: "sticky", usage: 0x700e0, down: true) }
        await queue.drain(); queue.release(); await queue.drain()
        let keys = await sink.keyEvents(); XCTAssertEqual(keys.map(\.down), [true, false])
        await input.close()
    }
    @MainActor func testReleaseInvalidatesPendingDownBeforeReactivation() async throws {
        let sink = SessionInputRecorder(), input = RemoteInputEngine(sink: sink), queue = SessionInputQueue(input)
        queue.send { try await $0.setControl(true) }
        queue.send { try await $0.key(owner: "cancelled", usage: 0x70004, down: true) }
        queue.release()
        queue.send { try await $0.setControl(true) }
        queue.send { try await $0.key(owner: "next", usage: 0x70005, down: true) }
        queue.send { try await $0.key(owner: "next", usage: 0x70005, down: false) }
        await queue.drain()
        let keys = await sink.keyEvents(); XCTAssertEqual(keys.map(\.usage), [0x70005, 0x70005])
        await input.close()
    }
}
