import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

final class ClipboardAndAnnotationTests: XCTestCase {
    func testCompletedStrokeEraseAndClearUndoRedo() async throws {
        let peer = TestPeer(), engine = AnnotationEngine(peer: peer)
        try await engine.start(); try await engine.show(true)
        let first = Fpp.Stroke(id: 1,screen: 0,points: [.init(x: 0.1,y: 0.2)],width: 3,color: 0xff123456)
        var next = first; next.points = [.init(x: 0.4,y: 0.5)]
        try await engine.draw(first); try await engine.draw(next)
        XCTAssertFalse(engine.state.value!.canUndo)
        try await engine.commitStroke(id: 1,screen: 0); XCTAssertTrue(engine.state.value!.canUndo)
        try await engine.undo(); XCTAssertTrue(engine.state.value!.strokes.isEmpty); XCTAssertTrue(engine.state.value!.canRedo)
        try await engine.redo(); XCTAssertEqual(engine.state.value!.strokes[.init(id: 1,screen: 0)]?.points.count,2)
        try await engine.erase(id: 1,screen: 0); XCTAssertTrue(engine.state.value!.strokes.isEmpty)
        try await engine.undo(); XCTAssertEqual(engine.state.value!.strokes.count,1)
        try await engine.board(screen: 0,color: 0xffffffff); try await engine.clear(); XCTAssertTrue(engine.state.value!.boards.isEmpty)
        try await engine.undo(); XCTAssertEqual(engine.state.value!.boards[0],0xffffffff); XCTAssertEqual(engine.state.value!.strokes.count,1)
        try await engine.redo(); XCTAssertTrue(engine.state.value!.strokes.isEmpty)
        let frames = await peer.frames(); let ops = try frames.filter { $0.frameType == .annotation }.compactMap { try Fpp.AnnotationMessage.decode($0.body).op }
        XCTAssertTrue(ops.contains { if case .restore = $0 { return true }; return false })
        try await engine.show(false); XCTAssertFalse(engine.state.value!.canUndo); XCTAssertFalse(engine.state.value!.canRedo)
        await engine.close()
    }
    func testRemoteResetClearsHistoryAndLargeClearUsesBatches() async throws {
        let peer = TestPeer(), engine = AnnotationEngine(peer: peer); try await engine.start()
        for id: UInt32 in 1...17 { try await engine.draw(.init(id: id,points: [.init(x: 0.5,y: 0.5)],width: 1)); try await engine.commitStroke(id: id,screen: 0) }
        try await engine.clear(); await peer.clear(); try await engine.undo()
        let frames = await peer.frames(), batches = try frames.compactMap { frame -> Int? in if case .restore(let strokes) = try Fpp.AnnotationMessage.decode(frame.body).op { return strokes.strokes.count }; return nil }
        XCTAssertEqual(batches,[8,8,1])
        try await peer.push(.annotation,Fpp.AnnotationMessage(op: .reset(.init())))
        XCTAssertFalse(engine.state.value!.canUndo); XCTAssertFalse(engine.state.value!.canRedo); XCTAssertTrue(engine.state.value!.strokes.isEmpty)
        await engine.close()
    }
    func testClipboardUnicodeLineEndingsAndNoPlaintextFailureModel() throws {
        XCTAssertEqual(try ClipboardEngine.decodeText(ClipboardEngine.encodeText("中文🙂\nA\r\nB")),"中文🙂\nA\nB")
        XCTAssertEqual(ClipboardEngine.encodeText("A"),Data([65,0,0,0]))
        XCTAssertThrowsError(try ClipboardEngine.decodeText(Data([1])))
        XCTAssertEqual(clipboardFailureReason(PeerRequestException("forbidden",reason: "secret clipboard contents")),.permissionDenied)
        XCTAssertFalse(String(describing: ClipboardSyncEvent.failed(.permissionDenied)).contains("secret"))
    }
    func testAutoClipboardSuccessAndClassifiedFailures() async throws {
        for reason: ClipboardFailureReason? in [nil,.timeout,.permissionDenied,.transferFailed] {
            let peer = TestPeer(), bulk = BulkTransfer(peer: peer), engine = ClipboardEngine(peer: peer,bulk: bulk)
            try await bulk.start(); try await engine.start()
            await peer.setRequest { _,_ in
                switch reason {
                case .timeout: throw OperationError.timeout
                case .permissionDenied: throw PeerRequestException("forbidden")
                case .transferFailed: throw OperationError.unavailable
                case nil: let bytes = ClipboardEngine.encodeText("private text"); return Fpp.ClipboardMessage(body: .data(.init(size: UInt64(bytes.count),inline: bytes))).encode()
                }
            }
            let events = engine.syncEvents.stream(), text = engine.remoteText.stream()
            let waiting = Task { try await withTimeout(2000) { for await value in events { return value }; throw OperationError.closed } }
            try await peer.push(.clipboard,Fpp.ClipboardMessage(body: .offer(.init(offer: 42,formats: [.init(id: ClipboardEngine.textFormat)]))))
            let event = try await waiting.value; XCTAssertEqual(event,reason.map { .failed($0) } ?? .synced)
            if reason == nil { let value = try await withTimeout(2000) { for await value in text { return value }; throw OperationError.closed }; XCTAssertEqual(value,"private text") }
            await engine.close(); await bulk.close()
        }
    }
    func testDeniedOfferEmitsPermissionFailureWithoutRequest() async throws {
        let peer = TestPeer(), bulk = BulkTransfer(peer: peer), engine = ClipboardEngine(peer: peer,bulk: bulk,allowed: { false })
        try await engine.start(); var events = engine.syncEvents.stream().makeAsyncIterator()
        try await peer.push(.clipboard,Fpp.ClipboardMessage(body: .offer(.init(offer: 1,formats: [.init(id: 13)]))))
        let event = await events.next(); XCTAssertEqual(event,.failed(.permissionDenied)); await engine.close(); await bulk.close()
    }
}
