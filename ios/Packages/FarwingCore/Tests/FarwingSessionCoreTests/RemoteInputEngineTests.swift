import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

final class RemoteInputEngineTests: XCTestCase {
    func testInputSinkUsesControlLaneForInputTouchAndPen() async throws {
        let peer = TestPeer()
        await peer.setSent { _, channel in XCTAssertEqual(channel, FppChannels.CONTROL) }
        let sink = PeerRemoteInputSink(peer: peer)
        try await sink.send(type: .input, body: Fpp.InputMessage().encode())
        try await sink.send(type: .touch, body: Fpp.Touch().encode())
        try await sink.send(type: .pen, body: Fpp.Pen().encode())
        let frames = await peer.frames(); XCTAssertEqual(frames.count, 3)
    }
    private func box() throws -> VideoViewport { try .init(screenId: 3,left: 100,top: 50,width: 1000,height: 500) }
    func testCapturedHardwareMouseUsesAbsoluteCoordinatesInBothModes() async throws {
        for mode in [InputMode.directTouch, .pointerMouse] {
            let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
            try await input.configure(mode: mode, features: []); try await input.setControl(true)
            try await input.hardwarePointer(dx: 100, dy: -50, viewport: viewport)
            let events = try await sink.input()
            XCTAssertEqual(events, [.mouseAbsolute(.init(screenId: 3, x: 0.6, y: 0.4))])
            XCTAssertEqual(input.localPointer.value, .init(x: 0.6, y: 0.4))
            await input.close()
        }
    }
    func testCapturedMouseSensitivityAndScreenEdges() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.setControl(true)
        try await input.hardwarePointer(dx: 100, dy: 0, viewport: viewport, sensitivity: 200)
        XCTAssertEqual(try XCTUnwrap(input.localPointer.value).x, 0.7, accuracy: 0.0001)
        try await input.hardwarePointer(dx: 10_000, dy: -10_000, viewport: viewport)
        XCTAssertEqual(input.localPointer.value, .init(x: 1, y: 0))
        await input.close()
    }
    func testCapturedMouseIgnoresInactiveAndNonfiniteMovement() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.hardwarePointer(dx: 100, dy: 50, viewport: viewport)
        try await input.setControl(true)
        try await input.hardwarePointer(dx: .nan, dy: 0, viewport: viewport)
        try await input.hardwarePointer(dx: 0, dy: .infinity, viewport: viewport)
        let events = try await sink.input(); XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(input.localPointer.value, .init())
        await input.close()
    }
    func testCapturedMouseStartsAtNewScreenCenter() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.setControl(true)
        try await input.hardwarePointer(dx: 100, dy: 0, viewport: viewport)
        let next = try VideoViewport(screenId: 4, left: 0, top: 0, width: 1000, height: 500)
        try await input.hardwarePointer(dx: 0, dy: 50, viewport: next)
        XCTAssertEqual(input.localPointer.value, .init(x: 0.5, y: 0.6))
        let events = try await sink.input(); XCTAssertEqual(events.last, .mouseAbsolute(.init(screenId: 4, x: 0.5, y: 0.6)))
        await input.close()
    }
    func testDirectFallbackTwoFingerScrollReleasesLeftAndWaitsForAllFingers() async throws {
        let sink = InputRecorder()
        let input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.configure(mode: .directTouch,features: [],tabletTouch: false); try await input.setControl(true)
        try await input.touch(pointerId: 1,phase: .down,viewport: viewport,x: 300,y: 200)
        try await input.touch(pointerId: 2,phase: .down,viewport: viewport,x: 500,y: 200)
        try await input.touch(pointerId: 1,phase: .move,viewport: viewport,x: 300,y: 220)
        try await input.touch(pointerId: 2,phase: .move,viewport: viewport,x: 500,y: 220)
        let events = try await sink.input()
        XCTAssertEqual(events.filter { if case .mouseButton = $0 { return true }; return false },[.mouseButton(.init(button: 1,down: true)),.mouseButton(.init(button: 1,down: false))])
        XCTAssertTrue(events.contains(.mouseWheel(.init(dx: 0,dy: -30))))
        await sink.clear(); try await input.touch(pointerId: 2,phase: .up,viewport: viewport,x: 500,y: 220); try await input.touch(pointerId: 1,phase: .move,viewport: viewport,x: 320,y: 240)
        let remaining = try await sink.input(); XCTAssertTrue(remaining.isEmpty)
        try await input.touch(pointerId: 1,phase: .up,viewport: viewport,x: 320,y: 240)
        try await input.touch(pointerId: 3,phase: .down,viewport: viewport,x: 300,y: 200)
        let next = try await sink.input(); XCTAssertTrue(next.contains(.mouseButton(.init(button: 1,down: true))))
        await input.close()
    }
    func testNativeTouchTracksCoordinatesAndCancelsOnPermissionLoss() async throws {
        let sink = InputRecorder(), viewport = try box(), input = RemoteInputEngine(sink: sink)
        try await input.configure(mode: .directTouch,features: [FppFeature.TOUCH]); try await input.setControl(true)
        try await input.touch(pointerId: 99,phase: .down,viewport: viewport,x: 350,y: 300,pressure: 2)
        XCTAssertEqual(input.localPointer.value,.init(x: 0.25,y: 0.5))
        try await input.touch(pointerId: 100,phase: .down,viewport: viewport,x: 500,y: 400)
        let frames = await sink.all(), touch = try Fpp.Touch.decode(XCTUnwrap(frames.last { $0.frameType == .touch }).body)
        XCTAssertEqual(touch.contacts.map(\.id),[1,2]); XCTAssertEqual(touch.contacts[0].phase,Fpp.TouchPhase.move.rawValue); XCTAssertEqual(touch.contacts[0].pressure,1)
        let mouse = try await sink.input(); XCTAssertTrue(mouse.allSatisfy { if case .heartbeat = $0 { return true }; return false })
        try await input.setControl(false); let released = await sink.all(); XCTAssertEqual(try Fpp.Touch.decode(XCTUnwrap(released.last { $0.frameType == .touch }).body).contacts,[])
        await input.close()
    }
    func testPointerRelativeTouchSendsAbsoluteAndFloatingDrag() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.configure(mode: .pointerMouse,features: []); try await input.setControl(true)
        try await input.touch(pointerId: 1,phase: .down,viewport: viewport,x: 200,y: 200,eventTimeMs: 0)
        try await input.touch(pointerId: 1,phase: .move,viewport: viewport,x: 300,y: 250,eventTimeMs: 10)
        let moved = try await sink.input(); XCTAssertTrue(moved.contains(.mouseAbsolute(.init(screenId: 3,x: 0.6,y: 0.6))))
        try await input.floatingLeft(phase: .down,viewport: viewport)
        try await input.floatingLeft(phase: .move,dx: 100,dy: -50,viewport: viewport)
        XCTAssertEqual(input.localPointer.value,.init(x: 0.7,y: 0.5))
        try await input.floatingLeft(phase: .up,viewport: viewport); await input.close()
    }
    func testOwnerTrackingShortcutsAndTextBoundaries() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink)
        let disabled = try await input.text("a"); XCTAssertFalse(disabled)
        try await input.configure(mode: .directTouch,features: [FppFeature.INPUT_TEXT]); try await input.setControl(true)
        let empty = try await input.text(""), zero = try await input.textControl(.backspace,count: 0); XCTAssertFalse(empty); XCTAssertFalse(zero)
        try await input.key(owner: "physical",usage: 0x700e0,down: true); try await input.key(owner: "soft",usage: 0x700e0,down: true)
        try await input.key(owner: "soft",usage: 0x700e0,down: false); let held = try await sink.input()
        XCTAssertEqual(held.filter { if case .key = $0 { return true }; return false },[.key(.init(usage: 0x700e0,down: true))])
        let text = String(repeating: "中🙂",count: 700); let sent = try await input.text(text); XCTAssertTrue(sent)
        let events = try await sink.input(); let parts = events.compactMap { event -> String? in if case .text(let value) = event { return value.value }; return nil }
        XCTAssertEqual(parts.joined(),text); XCTAssertTrue(parts.allSatisfy { $0.utf8.count <= 2048 })
        let control = try await input.textControl(.forwardDelete,count: 100); XCTAssertTrue(control)
        try await input.setControl(false); let released = try await sink.input(); XCTAssertTrue(released.contains(.key(.init(usage: 0x700e0)))); XCTAssertTrue(released.contains(.textControl(.init(kind: 2,count: 64))))
        await input.close()
    }
    func testPointerTwoFingerTapAndDoubleTapDrag() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.configure(mode: .pointerMouse,features: []); try await input.setControl(true)
        try await input.touch(pointerId: 1,phase: .down,viewport: viewport,x: 200,y: 200,eventTimeMs: 1000)
        try await input.touch(pointerId: 2,phase: .down,viewport: viewport,x: 300,y: 200,eventTimeMs: 1010)
        try await input.touch(pointerId: 2,phase: .up,viewport: viewport,x: 300,y: 200,eventTimeMs: 1020)
        try await input.touch(pointerId: 1,phase: .up,viewport: viewport,x: 200,y: 200,eventTimeMs: 1030)
        let right = try await sink.input()
        XCTAssertEqual(right.filter { if case .mouseButton = $0 { return true }; return false },[.mouseButton(.init(button: 2,down: true)),.mouseButton(.init(button: 2,down: false))])
        await sink.clear()
        try await input.touch(pointerId: 1,phase: .down,viewport: viewport,x: 200,y: 200,eventTimeMs: 2000)
        try await input.touch(pointerId: 1,phase: .up,viewport: viewport,x: 200,y: 200,eventTimeMs: 2050)
        await sink.clear()
        try await input.touch(pointerId: 1,phase: .down,viewport: viewport,x: 200,y: 200,eventTimeMs: 2100)
        try await input.touch(pointerId: 1,phase: .move,viewport: viewport,x: 250,y: 200,eventTimeMs: 2150)
        try await input.touch(pointerId: 1,phase: .up,viewport: viewport,x: 250,y: 200,eventTimeMs: 2200)
        let drag = try await sink.input()
        XCTAssertEqual(drag.filter { if case .mouseButton = $0 { return true }; return false },[.mouseButton(.init(button: 1,down: true)),.mouseButton(.init(button: 1,down: false))])
        XCTAssertTrue(drag.contains(.mouseAbsolute(.init(screenId: 3,x: 0.55,y: 0.5))))
        await input.close()
    }
    func testNativeTouchLimitAndModeChangeRelease() async throws {
        let sink = InputRecorder(), input = RemoteInputEngine(sink: sink), viewport = try box()
        try await input.configure(mode: .directTouch,features: [FppFeature.TOUCH]); try await input.setControl(true)
        for id in 1...11 { try await input.touch(pointerId: id,phase: .down,viewport: viewport,x: 200+Double(id),y: 200) }
        let frames = await sink.all(), touches = try frames.filter { $0.frameType == .touch }.map { try Fpp.Touch.decode($0.body) }
        XCTAssertEqual(touches.count,10); XCTAssertEqual(touches.last?.contacts.count,10)
        try await input.configure(mode: .pointerMouse,features: [FppFeature.TOUCH])
        let released = await sink.all(); let last = try Fpp.Touch.decode(XCTUnwrap(released.last { $0.frameType == .touch }).body)
        XCTAssertTrue(last.contacts.isEmpty); XCTAssertEqual(input.localPointer.value,.init())
        await input.close()
    }
}
