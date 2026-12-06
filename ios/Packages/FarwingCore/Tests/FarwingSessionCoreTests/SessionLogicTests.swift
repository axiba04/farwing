import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

final class SessionLogicTests: XCTestCase {
    func testExitGuardTimeoutResetAndConfirmation() {
        var guarder = SessionExitGuard()
        XCTAssertEqual(guarder.back(nowMs: 0,activeTransfers: 0,lockOnExit: false),.hint)
        XCTAssertEqual(guarder.back(nowMs: 2000,activeTransfers: 0,lockOnExit: false),.disconnect)
        XCTAssertEqual(guarder.back(nowMs: 3000,activeTransfers: 0,lockOnExit: false),.hint)
        XCTAssertEqual(guarder.back(nowMs: 5001,activeTransfers: 0,lockOnExit: false),.hint)
        guarder.reset(); XCTAssertEqual(guarder.back(nowMs: 5002,activeTransfers: 0,lockOnExit: false),.hint)
        XCTAssertEqual(guarder.back(nowMs: 5003,activeTransfers: 1,lockOnExit: false),.confirm)
        XCTAssertEqual(guarder.back(nowMs: 5004,activeTransfers: 0,lockOnExit: true),.confirm)
        XCTAssertEqual(guarder.back(nowMs: 5005,activeTransfers: 0,lockOnExit: false),.hint)
        XCTAssertTrue(exitConfirmationText(activeTransfers: 2,lockOnExit: true,backgroundAvailable: true).contains("暂不锁定"))
    }
    func testFourDockEdgesTiesAndRestoration() {
        let positions: [(Float,Float,ToolbarDockEdge)] = [(5,200,.left),(450,200,.right),(200,5,.top),(200,550,.bottom)]
        for (x,y,expected) in positions {
            let dock = resolveToolbarDock(x: x,y: y,size: 50,width: 500,height: 600,edgeGap: 5)
            XCTAssertEqual(dock.edge,expected); XCTAssertTrue((0...1).contains(dock.ratio))
            let pos = toolbarDockPosition(edge: dock.edge,ratio: dock.ratio,size: 50,width: 500,height: 600,edgeGap: 5)
            let again = resolveToolbarDock(x: pos.x,y: pos.y,size: 50,width: 500,height: 600,edgeGap: 5); XCTAssertEqual(again,dock)
        }
        XCTAssertEqual(resolveToolbarDock(x: 445,y: 5,size: 50,width: 500,height: 600,edgeGap: 5).edge,.right)
        let tiny = toolbarDockPosition(edge: .bottom,ratio: .nan,size: 50,width: 10,height: 10,edgeGap: 10); XCTAssertEqual(tiny.x,0); XCTAssertEqual(tiny.y,0)
        let clipped = toolbarDockPosition(edge: .left,ratio: 10,size: 50,width: 500,height: 600,edgeGap: 5); XCTAssertEqual(clipped.y,545)
    }
    func testToolbarAutoHideAndPanelObstruction() {
        var toolbar = SessionToolbarStateMachine(); XCTAssertEqual(toolbar.state,.hidden)
        toolbar.update(now: 0,playing: true,mode: .globalHide,panelOpen: false); XCTAssertEqual(toolbar.state,.expanded)
        toolbar.tick(now: 4999); XCTAssertEqual(toolbar.state,.expanded); toolbar.tick(now: 5000); XCTAssertEqual(toolbar.state,.collapsed)
        toolbar.tapHandle(now: 5100); XCTAssertFalse(toolbar.panelOpen); XCTAssertEqual(toolbar.state, .expanded)
        toolbar.tapOperations(now: 5101); XCTAssertTrue(toolbar.panelOpen); XCTAssertNil(toolbar.collapseAt)
        toolbar.tapOutside(now: 5200); XCTAssertFalse(toolbar.panelOpen); toolbar.tick(now: 5650); XCTAssertEqual(toolbar.state,.collapsed)
        toolbar.update(now: 6000,playing: true,mode: .neverHide,panelOpen: false); toolbar.tick(now: 50_000); XCTAssertEqual(toolbar.state,.expanded)
        toolbar.update(now: 60_000,playing: true,mode: .neverHide,panelOpen: false,keyboard: true); XCTAssertEqual(toolbar.state,.hidden)
    }
    func testHandleExpandsOnlyRailAndRestartsItsIdleDeadline() {
        var toolbar = SessionToolbarStateMachine()
        toolbar.update(now: 0, playing: true, mode: .globalHide, panelOpen: false)
        toolbar.tick(now: 5_000); toolbar.tapHandle(now: 6_000)
        XCTAssertEqual(toolbar.state, .expanded); XCTAssertFalse(toolbar.panelOpen)
        XCTAssertEqual(toolbar.collapseAt, 11_000)
        toolbar.tick(now: 10_999); XCTAssertEqual(toolbar.state, .expanded)
        toolbar.tick(now: 11_000); XCTAssertEqual(toolbar.state, .collapsed)
        toolbar.tapHandle(now: 12_000); toolbar.tapOperations(now: 12_100)
        XCTAssertTrue(toolbar.panelOpen); XCTAssertNil(toolbar.collapseAt)
        toolbar.tapOperations(now: 12_200)
        XCTAssertFalse(toolbar.panelOpen); XCTAssertEqual(toolbar.collapseAt, 17_200)
    }
    func testHandleCanExpandRailAndOpenPanelInOneTap() {
        var toolbar = SessionToolbarStateMachine()
        toolbar.update(now: 0, playing: true, mode: .globalHide, panelOpen: false)
        toolbar.tick(now: 5_000); XCTAssertEqual(toolbar.state, .collapsed)
        toolbar.tapHandle(now: 6_000, openPanel: true)
        XCTAssertEqual(toolbar.state, .expanded); XCTAssertTrue(toolbar.panelOpen)
        XCTAssertNil(toolbar.collapseAt)
        toolbar.tick(now: 20_000)
        XCTAssertEqual(toolbar.state, .expanded); XCTAssertTrue(toolbar.panelOpen)
        toolbar.tapOperations(now: 20_100)
        XCTAssertFalse(toolbar.panelOpen); XCTAssertEqual(toolbar.collapseAt, 25_100)
        toolbar.tick(now: 25_100); XCTAssertEqual(toolbar.state, .collapsed)
    }
    func testHandleDoesNotOpenPanelUnlessCollapsed() {
        var toolbar = SessionToolbarStateMachine()
        toolbar.tapHandle(now: 0, openPanel: true)
        XCTAssertEqual(toolbar.state, .hidden); XCTAssertFalse(toolbar.panelOpen)
        toolbar.update(now: 1_000, playing: true, mode: .globalHide, panelOpen: false)
        toolbar.tapHandle(now: 2_000, openPanel: true)
        XCTAssertEqual(toolbar.state, .expanded); XCTAssertFalse(toolbar.panelOpen)
        XCTAssertEqual(toolbar.collapseAt, 6_000)
        toolbar.update(now: 3_000, playing: true, mode: .globalHide, panelOpen: false, keyboard: true)
        toolbar.tapHandle(now: 4_000, openPanel: true)
        XCTAssertEqual(toolbar.state, .hidden); XCTAssertFalse(toolbar.panelOpen)
    }
    func testDisplayRestoresOnceAndNeverUsesRemovedScreen() throws {
        var prefs = AppPreferences(installationId: "id",seed: "seed"); prefs.updateDeviceDisplayPref("host") { $0.screenId = 2; $0.width = 1920; $0.height = 1080; $0.scale = 150 }
        var saved = prefs.effectiveDisplay("host")
        let target = Fpp.Display(id: 2,width: 1280,height: 720,modes: [.init(width: 1280,height: 720),.init(width: 1920,height: 1080)],scale: 100,scales: [100,150])
        let screens = Fpp.Displays(displays: [.init(id: 1),target],active: 1), caps: Set<String> = [Caps.VIEW,Caps.DISPLAY], features: Set<String> = [FppFeature.DISPLAY_CONFIG]
        var restore = SessionDisplayRestore()
        XCTAssertNil(restore.take(ready: false,purpose: .desktop,watchOnly: false,saved: saved,displays: screens,permissions: caps,features: features))
        let plan = try XCTUnwrap(restore.take(ready: true,purpose: .desktop,watchOnly: false,saved: saved,displays: screens,permissions: caps,features: features))
        XCTAssertEqual(plan.target,2); XCTAssertTrue(plan.capture); XCTAssertEqual(plan.mode,.init(width: 1920,height: 1080)); XCTAssertEqual(plan.scale,150)
        XCTAssertNil(restore.take(ready: true,purpose: .desktop,watchOnly: false,saved: saved,displays: screens,permissions: caps,features: features))
        saved.screenId = 99; var removed = SessionDisplayRestore()
        XCTAssertNil(removed.take(ready: true,purpose: .desktop,watchOnly: false,saved: saved,displays: screens,permissions: caps,features: features))
        saved.screenId = 2; var restricted = SessionDisplayRestore()
        let captureOnly = restricted.take(ready: true,purpose: .desktop,watchOnly: false,saved: saved,displays: screens,permissions: [Caps.VIEW],features: [])
        XCTAssertEqual(captureOnly?.capture,true); XCTAssertNil(captureOnly?.mode); XCTAssertNil(captureOnly?.scale)
        for purpose in [API.Purpose.files,.audio] { var other = SessionDisplayRestore(); XCTAssertNil(other.take(ready: true,purpose: purpose,watchOnly: false,saved: saved,displays: screens,permissions: caps,features: features)) }
    }
    func testMbpsPresetsAndLocalResolution() {
        XCTAssertEqual(formatBitrateMbps(500),"0.5 Mbps"); XCTAssertEqual(formatBitrateMbps(8000),"8 Mbps"); XCTAssertEqual(formatBitrateMbps(15500),"15.5 Mbps")
        XCTAssertEqual(formatBitrateMbps(99999),"50 Mbps"); XCTAssertEqual(snapBitrateKbps(1249),1000); XCTAssertEqual(snapBitrateKbps(1250),1500)
        XCTAssertTrue(DisplayQualityPreset.allCases.filter { $0 != .auto }.allSatisfy { $0.subtitle.contains("Mbps") && !$0.subtitle.contains("kbps") })
        let local = virtualDisplayPresets(deviceWidth: 1921,deviceHeight: 1081); XCTAssertEqual(local.count,4); XCTAssertEqual(local.first?.label,"1920×1080（本机分辨率）")
        XCTAssertEqual(virtualDisplayPresets(deviceWidth: 0,deviceHeight: -1).count,4)
    }
    func testCursorPolicyAndNativeSize() {
        XCTAssertFalse(CursorPolicy.showLocalPointer()); XCTAssertTrue(CursorPolicy.remoteCursorCaptureWanted()); XCTAssertFalse(CursorPolicy.remoteCursorCaptureWanted(userWantsCursor: false))
        XCTAssertEqual(cursorDrawScale(shapeWidth: 64,shapeHeight: 64,viewportWidth: 3200,remoteWidth: 3200,density: 2.625),1,accuracy: 0.001)
        XCTAssertEqual(cursorDrawScale(shapeWidth: 32,shapeHeight: 32,viewportWidth: 1080,remoteWidth: 3840,density: 3),54.0/32,accuracy: 0.001)
        XCTAssertEqual(cursorDrawScale(shapeWidth: 64,shapeHeight: 64,viewportWidth: 9600,remoteWidth: 3200,density: 2.625),105.0/64,accuracy: 0.001)
        XCTAssertEqual(resolveMouseControlsLayout(mode: .directTouch,mouseButtons: true,virtualMouse: true,keyboard: false,drawer: false,files: false,annotations: false),.touchVirtualDisc)
        XCTAssertEqual(resolveMouseControlsLayout(mode: .immersiveMouse,mouseButtons: true,virtualMouse: true,keyboard: false,drawer: false,files: false,annotations: false),.none)
    }
    func testViewportPinchAndKeyboardEdgePanning() throws {
        let geometry = try SessionViewportMath.Geometry(width: 1000,height: 1000,videoWidth: 1920,videoHeight: 1080,fill: false)
        let fit = try geometry.viewport(screen: 1,transform: .init()); XCTAssertEqual(fit.width,1000); XCTAssertEqual(fit.height,563)
        let zoom = geometry.pinch(transform: .init(),factor: 2,oldX: 500,oldY: 500,x: 550,y: 500); XCTAssertEqual(zoom.zoom,2); XCTAssertEqual(zoom.panX,50)
        XCTAssertEqual(geometry.constrain(.init(zoom: .nan,panX: .infinity,panY: -.infinity)),.init())
        let viewport = try VideoViewport(screenId: 1,left: -500,top: 0,width: 2000,height: 1000)
        let step = computePointerEdgeStep(currentX: 8,currentY: 500,deltaX: -20,deltaY: 0,containerWidth: 1000,containerHeight: 1000,viewport: viewport,insets: .init(edgeMarginPx: 8))
        XCTAssertEqual(step.pointerX,8); XCTAssertEqual(step.translateSurfaceX,20); XCTAssertTrue(step.snappedX)
        XCTAssertEqual(keyboardAvoidanceShift(viewportTop: 0,viewportBottom: 1000,containerHeight: 1000,keyboardHeight: 300,pointerY: 900,marginPx: 10),-210)
        XCTAssertThrowsError(try VideoViewport(screenId: 0,left: 0,top: 0,width: 0,height: 10))
    }
    func testShortcutComposition() {
        XCTAssertEqual(combinationStatus([0xe1,0xe0,0x04]),"已按住：Ctrl + Shift")
        XCTAssertEqual(combinationStatus([0x04]),"")
        XCTAssertEqual(composeShortcut(modifiers: ["Win","Ctrl","Shift"],mainKey: "PrintScreen"),"Ctrl+Shift+Win+PrtScr")
    }
}
