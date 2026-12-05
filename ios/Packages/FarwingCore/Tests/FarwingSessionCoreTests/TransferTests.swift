import XCTest
import Foundation
import FarwingProtocol
@testable import FarwingSessionCore

private actor DownloadHost {
    let peer: TestPeer
    let payload = Data(repeating: 0x51,count: 200)
    var transfer: UInt32 = 0, calls = 0, accepted: UInt64 = 0
    init(_ peer: TestPeer) { self.peer = peer }
    func request(_ type: FrameType,_ bytes: Data) async throws -> Data {
        guard type == .file else { return Data() }
        switch try Fpp.FileMessage.decode(bytes).body {
        case .download(let request): transfer = request.transfer; calls += 1; return Fpp.FileMessage(body: .manifest(.init(transfer: transfer,items: [.init(path: "file.bin",size: 200)]))).encode()
        case .downloadStart(let start):
            accepted = start.items[0].offset; let offset = accepted, id = transfer, full = calls > 1, peer = peer
            let end = full ? 200 : 100, part = payload.subdata(in: Int(offset)..<end)
            Task { try await peer.push(.transfer,Fpp.TransferChunk(stream: id,kind: Int32(TransferKind.FILE),offset: offset,data: part,last: full)) }
            return Fpp.FileMessage(body: .accepted(.init(offsets: [offset]))).encode()
        case .cancel: return Fpp.FileMessage(body: .done(.init())).encode()
        default: throw WireError.malformed("unexpected test request")
        }
    }
    func offset() -> UInt64 { accepted }
}

final class TransferTests: XCTestCase {
    private func directory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("farwing-tests-"+UUID().uuidString)
        try FileManager.default.createDirectory(at: url,withIntermediateDirectories: true); return url
    }
    func testPauseRetainsPartialAndSameResumeKeyCompletes() async throws {
        let dir = try directory(); defer { try? FileManager.default.removeItem(at: dir) }
        let peer = TestPeer(), host = DownloadHost(peer), bulk = BulkTransfer(peer: peer), engine = FileTransferEngine(peer: peer,bulk: bulk)
        await peer.setRequest { type,bytes in try await host.request(type,bytes) }; try await bulk.start(); try await engine.start()
        let target = try FileDownloadTarget(directory: dir), first = try await engine.download(paths: ["C:\\file.bin"],target: target,resumeKey: "resume")
        try await withTimeout(2000) { for await value in engine.progress.stream() { if value[first.id]?.transferred == 100 { return } }; throw OperationError.closed }
        await engine.pause(first.id); _ = await first.completion.result
        XCTAssertEqual(engine.progress.value?[first.id]?.state,.paused)
        let partial = dir.appendingPathComponent(".file.bin.farwing-part"); XCTAssertEqual(try Data(contentsOf: partial).count,100)
        let resumed = try await engine.download(paths: ["C:\\file.bin"],target: target,resumeKey: first.resumeKey)
        try await withTimeout(2000) { try await resumed.completion.value }
        let offset = await host.offset(); XCTAssertEqual(offset,100); XCTAssertEqual(engine.progress.value?[resumed.id]?.state,.complete)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent("file.bin")).count,200); XCTAssertFalse(FileManager.default.fileExists(atPath: partial.path))
        await engine.close(); await bulk.close()
    }
    func testCancelDiscardRemovesPausedPartial() async throws {
        let dir = try directory(); defer { try? FileManager.default.removeItem(at: dir) }
        let peer = TestPeer(), host = DownloadHost(peer), bulk = BulkTransfer(peer: peer), engine = FileTransferEngine(peer: peer,bulk: bulk)
        await peer.setRequest { type,bytes in try await host.request(type,bytes) }; try await bulk.start(); try await engine.start()
        let handle = try await engine.download(paths: ["file.bin"],target: FileDownloadTarget(directory: dir),resumeKey: "cancel")
        try await withTimeout(2000) { for await value in engine.progress.stream() { if value[handle.id]?.transferred == 100 { return } }; throw OperationError.closed }
        await engine.pause(handle.id); _ = await handle.completion.result; await engine.cancel(handle.id,discard: true)
        XCTAssertEqual(engine.progress.value?[handle.id]?.state,.cancelled); XCTAssertFalse(FileManager.default.fileExists(atPath: dir.appendingPathComponent(".file.bin.farwing-part").path))
        let frames = await peer.frames(); let cancels = try frames.compactMap { frame -> Fpp.FileCancel? in guard frame.frameType == .file else { return nil }; if case .cancel(let value) = try Fpp.FileMessage.decode(frame.body).body { return value }; return nil }
        XCTAssertTrue(cancels.contains { $0.discard && $0.key == "cancel" }); await engine.close(); await bulk.close()
    }
    func testUploadResumeTailAndCompletion() async throws {
        let bytes = Data(repeating: 7,count: 100), source = try UploadSource(item: .init(path: "a.bin",size: 100)) { offset,length in bytes.subdata(in: Int(offset)..<Int(offset)+length) }
        let hash = try FileResume.tail(reader: XCTUnwrap(source.reader),offset: 40)
        XCTAssertEqual(try FileResume.confirmed(source: source,plan: .init(offset: 40,tailSha256: hash)),40)
        XCTAssertEqual(try FileResume.confirmed(source: source,plan: .init(offset: 40,tailSha256: Data(repeating: 0,count: 32))),0)
        let peer = TestPeer(), bulk = BulkTransfer(peer: peer), engine = FileTransferEngine(peer: peer,bulk: bulk)
        try await bulk.start(); try await engine.start()
        await peer.setRequest { _,body in
            if case .upload(let request) = try Fpp.FileMessage.decode(body).body { return Fpp.FileMessage(body: .plan(.init(transfer: request.transfer,items: [.init(offset: 40,tailSha256: hash)]))).encode() }
            return Fpp.FileMessage(body: .done(.init())).encode()
        }
        await peer.setSent { frame,_ in if frame.frameType == .transfer { let chunk = try Fpp.TransferChunk.decode(frame.body); if chunk.last { try await peer.push(.file,Fpp.FileMessage(body: .itemDone(.init(transfer: chunk.stream,entry: chunk.entry)))) } } }
        let handle = try await engine.upload(directory: ":/Default",sources: [source]); try await withTimeout(2000) { try await handle.completion.value }
        XCTAssertEqual(engine.progress.value?[handle.id]?.transferred,100); XCTAssertEqual(engine.progress.value?[handle.id]?.state,.complete)
        await engine.close(); await bulk.close()
    }
    func testCreditWindowAndSafePaths() async throws {
        for path in ["../escape","/root","a//b","a/./b","a\\..\\b","a:stream","a.","a "] { XCTAssertThrowsError(try FileResume.safeRelative(path)) }
        XCTAssertEqual(try FileResume.safeRelative("a\\b.txt"),"a/b.txt")
        let peer = TestPeer(), bulk = BulkTransfer(peer: peer); try await bulk.start(); let reader = try await bulk.reader(kind: 1,id: 42)
        try await peer.push(.transfer,Fpp.TransferChunk(stream: 42,kind: 1,data: Data(repeating: 0,count: BulkTransfer.chunkBytes+1)))
        do { _ = try await reader.next(); XCTFail("Oversized chunk accepted") } catch {}
        await reader.close(); await bulk.close()
        let credit = TransferCredit(initial: 1); try await credit.send(size: 1) {}
        let blocked = Task { try await credit.send(size: 1) {} }; await credit.grant(2); try await blocked.value
        let sent = await credit.sent; XCTAssertEqual(sent,2); await credit.close()
        do { try await credit.send(size: 1) {}; XCTFail("Closed credit accepted") } catch {}
    }
}
