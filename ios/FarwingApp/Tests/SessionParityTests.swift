import XCTest
import UIKit
import SwiftUI
import FarwingProtocol
import FarwingSessionCore
@testable import Farwing

final class SessionParityTests: XCTestCase {
    func testLandscapePhoneToolbarUsesRightEdgeAndTrailingSafeArea() {
        let size = CGSize(width: 844, height: 390)
        XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .none, pipActive: false, size: size, tablet: false, safeArea: EdgeInsets()), .trailing(64))
        let safeArea = EdgeInsets(top: 10, leading: 44, bottom: 21, trailing: 44)
        XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .controls, pipActive: false, size: size, tablet: false, safeArea: safeArea), .trailing(108))
    }
    func testLandscapeTabletToolbarUsesWiderRightRail() {
        let size = CGSize(width: 1194, height: 834)
        XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .none, pipActive: false, size: size, tablet: true, safeArea: EdgeInsets()), .trailing(72))
        let safeArea = EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 12)
        XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .controls, pipActive: false, size: size, tablet: true, safeArea: safeArea), .trailing(84))
    }
    func testPortraitToolbarAlwaysUsesBottomIncludingOnTablet() {
        for tablet in [false, true] {
            let size = tablet ? CGSize(width: 834, height: 1194) : CGSize(width: 390, height: 844)
            XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .none, pipActive: false, size: size, tablet: tablet, safeArea: EdgeInsets()), .bottom(60))
            let safeArea = EdgeInsets(top: 44, leading: 0, bottom: 34, trailing: 12)
            XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .controls, pipActive: false, size: size, tablet: tablet, safeArea: safeArea), .bottom(94))
        }
    }
    func testSquareWindowUsesBottomToolbar() {
        XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: .none, pipActive: false, size: CGSize(width: 600, height: 600), tablet: true, safeArea: EdgeInsets()), .bottom(60))
    }
    func testCollapsedHiddenAndObstructedToolbarsReserveNoSpace() {
        let size = CGSize(width: 844, height: 390)
        for state in [SessionToolbarState.collapsed, .hidden] {
            for panel in [SessionPanel.none, .controls] {
                XCTAssertEqual(sessionToolbarPlacement(state: state, panel: panel, pipActive: false, size: size, tablet: false, safeArea: EdgeInsets()), .none)
            }
        }
        for panel in [SessionPanel.keyboard, .files, .annotations] {
            XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: panel, pipActive: false, size: size, tablet: false, safeArea: EdgeInsets()), .none)
        }
        for panel in [SessionPanel.none, .controls] {
            XCTAssertEqual(sessionToolbarPlacement(state: .expanded, panel: panel, pipActive: true, size: size, tablet: true, safeArea: EdgeInsets()), .none)
        }
    }
    func testToolbarReservedInsetsOnlyOccupyTheVisibleEdge() {
        XCTAssertEqual(sessionToolbarReservedInsets(.none), EdgeInsets())
        XCTAssertEqual(sessionToolbarReservedInsets(.trailing(108)), EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 108))
        XCTAssertEqual(sessionToolbarReservedInsets(.bottom(94)), EdgeInsets(top: 0, leading: 0, bottom: 94, trailing: 0))
    }
    func testEveryDrawerDestinationIsPresent() {
        XCTAssertEqual(Set(DrawerPage.allCases), Set([.home, .display, .resolution, .scale, .superScreen, .virtualDisplay, .removeVirtual, .security, .participants, .peripherals, .keyboard, .mouse, .more, .network, .toolbar, .advanced, .guide, .system]))
    }
    func testDisplayNavigationPopsOneLevelAtATime() {
        var navigation = SessionControlNavigation()
        XCTAssertEqual(navigation.page, .home); XCTAssertFalse(navigation.back())
        navigation.open(.display); navigation.open(.resolution)
        XCTAssertEqual(navigation.page, .resolution)
        XCTAssertTrue(navigation.back()); XCTAssertEqual(navigation.page, .display)
        XCTAssertTrue(navigation.back()); XCTAssertEqual(navigation.page, .home)
        XCTAssertFalse(navigation.back())
    }
    func testAllNestedPagesReturnToTheirOwnParent() {
        let branches: [(DrawerPage, [DrawerPage])] = [(.display, [.resolution, .scale, .superScreen, .virtualDisplay, .removeVirtual]), (.security, [.participants]), (.peripherals, [.keyboard, .mouse]), (.more, [.network, .toolbar, .advanced, .guide])]
        for (parent, children) in branches { for child in children {
            var navigation = SessionControlNavigation()
            navigation.open(parent); navigation.open(child); navigation.open(child)
            XCTAssertEqual(navigation.pages.count, 2)
            navigation.back(); XCTAssertEqual(navigation.page, parent)
            navigation.reset(); XCTAssertEqual(navigation.page, .home); XCTAssertTrue(navigation.pages.isEmpty)
        } }
    }
    func testViewOnlyGrantAllowsVideoSettingsWithoutControlGrant() {
        XCTAssertTrue(videoConfigurationAllowed(permissions: [Caps.VIEW]))
        XCTAssertFalse(videoConfigurationAllowed(permissions: [Caps.CONTROL, Caps.DISPLAY]))
        XCTAssertFalse(videoConfigurationAllowed(permissions: []))
    }
    func testRefreshRateCapNoticeAndSummary() {
        XCTAssertNil(frameRateCapNotice(fps: 60, maxRefreshHz: 59.94))
        XCTAssertEqual(frameRateCapNotice(fps: 144, maxRefreshHz: 119.88), "主机 144 帧 / 屏幕最高 120 Hz")
        XCTAssertEqual(displaySummaryLabel(fps: 144, maxRefreshHz: 120, qualityLabel: "高清"), "主机 144 / 屏幕 120 · 高清")
        XCTAssertEqual(displaySummaryLabel(fps: 60, maxRefreshHz: 120, qualityLabel: "6.5 Mbps"), "60帧 · 6.5 Mbps")
    }
    func testInvalidRefreshRatesNeverProduceMisleadingCap() {
        for rate in [Float.zero, -1, .nan, .infinity, Float(Int32.max)] { XCTAssertNil(frameRateCapNotice(fps: 60, maxRefreshHz: rate)) }
    }
    func testTouchSubtitleDistinguishesUnsupportedAndNotReady() {
        XCTAssertTrue(tabletTouchSubtitle(enabled: true, hostSupportsTouch: false, controlReady: true).contains("自动降级"))
        XCTAssertTrue(tabletTouchSubtitle(enabled: false, hostSupportsTouch: false, controlReady: true).contains("已关闭"))
        XCTAssertEqual(tabletTouchSubtitle(enabled: true, hostSupportsTouch: false, controlReady: false), tabletTouchSubtitle(enabled: true, hostSupportsTouch: true, controlReady: true))
    }
    func testCodecChoicesIntersectLocalDecodersWithHostLimits() {
        let auto = Fpp.Codec.unspecified.rawValue, h264 = Fpp.Codec.h264.rawValue, av1 = Fpp.Codec.av1.rawValue
        XCTAssertEqual(availableVideoCodecs(local: [.h264, .av1], limits: [h264]), [auto, h264])
        XCTAssertEqual(availableVideoCodecs(local: [.h264], limits: [av1]), [auto])
        XCTAssertEqual(availableVideoCodecs(local: [], limits: []), [auto])
        XCTAssertEqual(availableVideoCodecs(local: [.h264, .av1], limits: []), [auto, h264, av1])
        XCTAssertEqual(availableVideoCodecs(local: [.av1], limits: [999, av1]), [auto, av1])
    }
    func testTrafficEstimatesUseDecimalMegabytesAndOneDecimal() {
        XCTAssertEqual(trafficLabel(mobileTrafficMbPerMinute(2_000)), "使用流量时，预估消耗：15.0 MB/分钟")
        XCTAssertEqual(trafficLabel(mobileTrafficMbPerMinute(500)), "使用流量时，预估消耗：3.8 MB/分钟")
        XCTAssertEqual(trafficLabel(mobileTrafficMbPerMinute(50_000)), "使用流量时，预估消耗：375.0 MB/分钟")
    }
    func testDecodedFrameWinsOverDisplayMetadataAndAspectRatioFallback() {
        let display = Fpp.Display(width: 1920, height: 1080)
        XCTAssertEqual(videoGeometrySize(decoded: CGSize(width: 1280, height: 1024), screen: display), CGSize(width: 1280, height: 1024))
        XCTAssertEqual(videoGeometrySize(decoded: nil, screen: Fpp.Display(width: 2560, height: 1600)), CGSize(width: 2560, height: 1600))
        XCTAssertEqual(videoGeometrySize(decoded: nil, screen: nil), CGSize(width: 1920, height: 1080))
    }
    func testInvalidDecodedOrHostSizesFallBackSafely() {
        for size in [CGSize.zero, CGSize(width: -1, height: 500), CGSize(width: CGFloat.nan, height: 500), CGSize(width: 500, height: CGFloat.infinity)] {
            XCTAssertEqual(videoGeometrySize(decoded: size, screen: Fpp.Display(width: 800, height: 600)), CGSize(width: 800, height: 600))
        }
        XCTAssertEqual(videoGeometrySize(decoded: nil, screen: Fpp.Display(width: 1, height: 0)), CGSize(width: 1920, height: 1080))
    }
    func testKeyboardAvoidanceUsesIntersectionAndRespectsSafeArea() {
        let root = CGRect(x: 0, y: 44, width: 390, height: 766)
        XCTAssertEqual(keyboardOverlap(frame: CGRect(x: 0, y: 544, width: 390, height: 300), container: root), 266)
        XCTAssertEqual(keyboardOverlap(frame: CGRect(x: 0, y: 844, width: 390, height: 300), container: root), 0)
    }
    func testFloatingOrDifferentWindowKeyboardDoesNotShrinkStage() {
        let root = CGRect(x: 0, y: 0, width: 800, height: 600)
        XCTAssertEqual(keyboardOverlap(frame: CGRect(x: 100, y: 100, width: 300, height: 200), container: root), 0)
        XCTAssertEqual(keyboardOverlap(frame: CGRect(x: 900, y: 400, width: 400, height: 300), container: root), 0)
    }
    func testKeyboardCanCoverEntireShortLandscapeWindow() {
        XCTAssertEqual(keyboardOverlap(frame: CGRect(x: 0, y: 0, width: 700, height: 600), container: CGRect(x: 0, y: 44, width: 700, height: 256)), 256)
    }
    @MainActor func testOrientationDefaultsPermitPhoneAndTabletRotation() {
        XCTAssertEqual(OrientationLockController.defaultMask(tablet: false), .allButUpsideDown)
        XCTAssertEqual(OrientationLockController.defaultMask(tablet: true), .all)
    }
    func testRelayChangesWaitForOutstandingAnswer() {
        var policy = RelayNegotiationPolicy()
        XCTAssertFalse(policy.afterAnswer(linkReady: true))
        XCTAssertFalse(policy.changed(remoteSet: false, linkReady: true))
        XCTAssertFalse(policy.changed(remoteSet: false, linkReady: true))
        XCTAssertTrue(policy.afterAnswer(linkReady: true))
        policy.began(); XCTAssertFalse(policy.dirty); XCTAssertFalse(policy.afterAnswer(linkReady: true))
    }
    func testRelayChangeAfterAnswerCanNegotiateImmediately() {
        var policy = RelayNegotiationPolicy()
        XCTAssertTrue(policy.changed(remoteSet: true, linkReady: true))
        policy.began(); XCTAssertFalse(policy.afterAnswer(linkReady: true))
    }
    func testRelayUpdateSurvivesSignalingOutage() {
        var policy = RelayNegotiationPolicy()
        XCTAssertFalse(policy.changed(remoteSet: true, linkReady: false))
        XCTAssertFalse(policy.afterAnswer(linkReady: false)); XCTAssertTrue(policy.dirty)
        XCTAssertTrue(policy.afterAnswer(linkReady: true))
        policy.began(); XCTAssertFalse(policy.dirty)
    }
    func testDuplicateReadyEventDoesNotInterruptOutstandingAnswer() {
        var policy = RelayNegotiationPolicy()
        _ = policy.changed(remoteSet: false, linkReady: true)
        XCTAssertFalse(policy.afterLink(remoteSet: false, revisionChanged: false))
        XCTAssertTrue(policy.afterLink(remoteSet: true, revisionChanged: false))
        XCTAssertTrue(policy.afterLink(remoteSet: false, revisionChanged: true))
    }
    func testMouseDiscGeometryHitZonesAndGuardBand() {
        let geometry = MouseDiscGeometry(width: 118, height: 150, stroke: 2)
        XCTAssertEqual(geometry.hitZone(x: 118 * 0.84, y: 118 * 0.16), .close)
        XCTAssertEqual(geometry.hitZone(x: 118 * 0.70, y: 118 * 0.30), .none)
        XCTAssertEqual(geometry.hitZone(x: geometry.scrollRect.midX, y: geometry.scrollRect.midY), .scroll)
        XCTAssertEqual(geometry.hitZone(x: geometry.handleRect.midX, y: geometry.handleRect.midY), .handle)
        XCTAssertEqual(geometry.hitZone(x: 24, y: geometry.midY - 20), .left)
        XCTAssertEqual(geometry.hitZone(x: 94, y: geometry.midY - 20), .right)
        XCTAssertEqual(geometry.hitZone(x: 59, y: geometry.bodyRect.maxY - 12), .palm)
        XCTAssertEqual(geometry.hitZone(x: 0, y: 0), .none)
    }
    func testScrollIndicatorStrengthDecaysQuadratically() {
        XCTAssertEqual(scrollIndicatorStrength(direction: 0, elapsedMs: 10), 0)
        XCTAssertEqual(scrollIndicatorStrength(direction: 1, elapsedMs: 0), 1, accuracy: 0.001)
        XCTAssertEqual(scrollIndicatorStrength(direction: -1, elapsedMs: 110, durationMs: 220), -0.25, accuracy: 0.001)
        XCTAssertEqual(scrollIndicatorStrength(direction: 1, elapsedMs: 220, durationMs: 220), 0)
    }
    func testCombinationKeyStateRequiresExplicitEnableAndReleasesInReverse() {
        var state = CombinationKeyState()
        XCTAssertFalse(state.enabled)
        XCTAssertFalse(state.toggle(0xe0))
        XCTAssertTrue(state.sticky.isEmpty)
        XCTAssertEqual(state.setEnabled(true), [])
        XCTAssertTrue(state.toggle(0xe0))
        XCTAssertTrue(state.toggle(0xe1))
        XCTAssertTrue(state.contains(0xe0))
        XCTAssertEqual(state.setEnabled(false), [0xe1, 0xe0])
        XCTAssertTrue(state.sticky.isEmpty)
    }
    func testMacHostLocalizesModifierLabelsWithoutChangingUsage() {
        let winMods = PcKeyboard.modifiers(.compact, macHost: false)
        let macMods = PcKeyboard.modifiers(.compact, macHost: true)
        XCTAssertEqual(winMods.map(\.usage), macMods.map(\.usage))
        XCTAssertEqual(macMods.first { $0.usage == 0xe3 }?.label, "Cmd")
        XCTAssertEqual(macMods.first { $0.usage == 0xe2 }?.label, "Opt")
    }
    func testSharedDeviceDisablesToolsLackingGrants() {
        let own = API.Device(deviceId: "own-1", status: "online", wolSupported: true, owner: nil, granted: [])
        XCTAssertTrue(available(own, .files))
        XCTAssertTrue(available(own, .reboot))
        let shared = API.Device(deviceId: "sh-1", status: "online", wolSupported: true, owner: API.UserSummary(userId: "u1", username: "friend"), granted: [Caps.VIEW, Caps.AUDIO])
        XCTAssertTrue(available(shared, .view))
        XCTAssertTrue(available(shared, .audio))
        XCTAssertFalse(available(shared, .files))
        XCTAssertFalse(available(shared, .reboot))
        XCTAssertFalse(available(shared, .shutdown))
    }
    func testUnzoomedViewportCannotPanSoEdgePanDoesNotTrapPointer() throws {
        let geometry = try SessionViewportMath.Geometry(width: 844, height: 390, videoWidth: 1920, videoHeight: 1080, fill: false)
        let base = SessionViewportMath.Transform()
        XCTAssertEqual(geometry.constrain(.init(zoom: base.zoom, panX: -80, panY: -40)), base)
        let zoomed = SessionViewportMath.Transform(zoom: 2, panX: 0, panY: 0)
        XCTAssertNotEqual(geometry.constrain(.init(zoom: zoomed.zoom, panX: -80, panY: 0)), zoomed)
    }
}
