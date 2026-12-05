import Foundation
import FarwingProtocol

public enum ClipboardFailureReason: Sendable { case permissionDenied, timeout, transferFailed }
public enum ClipboardSyncEvent: Equatable, Sendable { case synced, failed(ClipboardFailureReason) }
public func clipboardFailureReason(_ error: Error) -> ClipboardFailureReason {
    if let error = error as? OperationError, error == .timeout { return .timeout }
    if let error = error as? PeerRequestException {
        let tokens = [error.code.lowercased(),error.reason.lowercased()]
        if tokens.contains("timeout") { return .timeout }
        if tokens.contains(where: { ["forbidden","revoked","denied","permission_denied","not_granted"].contains($0) }) { return .permissionDenied }
    }
    if (error as NSError).domain == NSCocoaErrorDomain && [NSFileReadNoPermissionError,NSFileWriteNoPermissionError].contains((error as NSError).code) { return .permissionDenied }
    return .transferFailed
}
public struct ImeTextOffer: Sendable { public let fetched: Task<Void,Error> }
public actor ClipboardEngine {
    public static let textFormat: UInt32 = 13, inlineLimit = 32*1024, maxText = 16*1024*1024
    public nonisolated let remoteText = EventStream<String>(), syncEvents = EventStream<ClipboardSyncEvent>()
    public var auto = true
    private struct LocalOffer: Sendable { let id: UInt32, text: String, encoded: Data, fetched: AsyncQueue<Bool>?
        var wire: Fpp.ClipboardBody { .offer(.init(offer: id,formats: [.init(id: ClipboardEngine.textFormat)])) }
    }
    private let peer: any PeerMessages, bulk: BulkTransfer, allowed: @Sendable () -> Bool, lock = AsyncMutex()
    private var local: LocalOffer?, lastRemote: String?, handler: UUID?, closed = false, fetchJob: Task<Void,Never>?, outbound: [UInt32:Task<Void,Never>] = [:]
    public init(peer: any PeerMessages, bulk: BulkTransfer, allowed: @escaping @Sendable () -> Bool = { true }) { self.peer = peer; self.bulk = bulk; self.allowed = allowed }
    public func start() async throws { guard handler == nil, !closed else { return }; handler = try await peer.on(type: .clipboard) { [weak self] frame in try await self?.handle(frame) } }
    public func setAuto(_ value: Bool) { auto = value }
    public func offer(_ text: String) async throws -> Bool { try await lock.withLock { try await self.publishOffer(text,nil) } }
    public func offerForIme(_ text: String) async throws -> ImeTextOffer? {
        let fetched = AsyncQueue<Bool>(capacity: 1)
        guard try await lock.withLock({ try await self.publishOffer(text,fetched) }) else { return nil }
        return ImeTextOffer(fetched: Task { _ = try await fetched.next(timeoutMs: 30_000) })
    }
    private func publishOffer(_ text: String,_ fetched: AsyncQueue<Bool>?) async throws -> Bool {
        guard !closed,allowed(),!text.isEmpty,text.utf16.count < Self.maxText/2 else { return false }
        if fetched == nil && (text == lastRemote || text == local?.text) { return false }
        let encoded = Self.encodeText(text); guard encoded.count <= Self.maxText else { return false }
        let id = await peer.nextId(); guard !closed,allowed() else { return false }
        let offer = LocalOffer(id: id,text: text,encoded: encoded,fetched: fetched), previous = local; local = offer
        await previous?.fetched?.close(CancellationError())
        do { try await peer.send(type: .clipboard,message: Fpp.ClipboardMessage(body: offer.wire)) }
        catch { if let fetched { if local?.id == id { local = nil }; await fetched.close(error) }; throw error }; return true
    }
    public func pull() async throws -> String? {
        guard allowed() else { throw PeerRequestException("forbidden") }
        let response = try await peer.request(type: .clipboard,message: Fpp.ClipboardMessage(body: .pull(.init())))
        guard case .offer(let offer) = try Fpp.ClipboardMessage.decode(response).body, offer.formats.contains(where: { $0.id == Self.textFormat }) else { return nil }
        return try await fetch(offer.offer)
    }
    private func fetch(_ offer: UInt32) async throws -> String {
        let stream = await peer.nextId(), reader = try await bulk.reader(kind: Int32(TransferKind.CLIPBOARD),id: stream)
        do {
            let result = try await withTimeout(30_000) { try await self.readOffer(offer,stream,reader) }
            await reader.close(); try Task.checkCancellation(); guard allowed() else { throw PeerRequestException("forbidden") }; lastRemote = result; return result
        } catch {
            await reader.close()
            let peer = peer
            let abort = Task { try? await withTimeout(500) { try await peer.send(type: .clipboard,message: Fpp.ClipboardMessage(body: .abort(.init(stream: stream)))) } }
            await abort.value; throw error
        }
    }
    private func readOffer(_ offer: UInt32,_ stream: UInt32,_ reader: BulkTransfer.Reader) async throws -> String {
        let response = try await peer.request(type: .clipboard,message: Fpp.ClipboardMessage(body: .fetch(.init(offer: offer,format: .init(id: Self.textFormat),stream: stream))),timeoutMs: 30_000)
        guard case .data(let data) = try Fpp.ClipboardMessage.decode(response).body, data.size <= UInt64(Self.maxText) else { throw WireError.limit("clipboard size") }
        let size = Int(data.size); var bytes = Data()
        if size <= Self.inlineLimit || !data.inline.isEmpty { guard data.inline.count == size else { throw WireError.malformed("clipboard inline size") }; bytes = data.inline }
        else {
            while true {
                let chunk = try await reader.next()
                guard chunk.entry == 0,chunk.offset == UInt64(bytes.count),chunk.data.count <= size-bytes.count,!chunk.data.isEmpty || chunk.last else { throw WireError.malformed("clipboard chunk") }
                bytes.append(chunk.data); try await reader.delivered(chunk.data.count,last: chunk.last); if chunk.last { break }
            }
            guard bytes.count == size else { throw WireError.malformed("clipboard length") }
        }
        return try Self.decodeText(bytes)
    }
    private func handle(_ frame: FppFrame) async throws {
        let body = try Fpp.ClipboardMessage.decode(frame.body).body
        if case .abort(let abort) = body { outbound[abort.stream]?.cancel(); return }
        let textOffer: Fpp.Offer? = { if case .offer(let offer) = body, offer.formats.contains(where: { $0.id == Self.textFormat }) { return offer }; return nil }()
        guard allowed() else {
            if auto, textOffer != nil, frame.requestId == 0 { syncEvents.emit(.failed(.permissionDenied)) }
            try await peer.reject(request: frame,code: "forbidden"); return
        }
        switch body {
        case .offer:
            if auto, let offer = textOffer, frame.requestId == 0 {
                fetchJob?.cancel(); fetchJob = Task {
                    do { let text = try await self.fetch(offer.offer); try Task.checkCancellation(); self.remoteText.emit(text); self.syncEvents.emit(.synced) }
                    catch { if !Task.isCancelled { self.syncEvents.emit(.failed(clipboardFailureReason(error))) } }
                }
            }
        case .pull: try await peer.respond(request: frame,message: Fpp.ClipboardMessage(body: local?.wire ?? .offer(.init())))
        case .fetch(let fetch): try await provide(frame,fetch)
        default: try await peer.reject(request: frame,code: "unsupported")
        }
    }
    private func provide(_ frame: FppFrame,_ fetch: Fpp.Fetch) async throws {
        guard frame.requestId != 0 else { return }
        guard let offer = local, offer.id == fetch.offer, fetch.format?.id == Self.textFormat else { try await peer.reject(request: frame,code: "not_found",reason: "format_unavailable"); return }
        let size = offer.encoded.count
        if size <= Self.inlineLimit { try await peer.respond(request: frame,message: Fpp.ClipboardMessage(body: .data(.init(size: UInt64(size),inline: offer.encoded)))); await offer.fetched?.offer(true); return }
        guard fetch.stream != 0,outbound[fetch.stream] == nil,outbound.count < 4 else { try await peer.reject(request: frame,code: "bad_request",reason: "invalid_stream"); return }
        let writer = try await bulk.writer(kind: Int32(TransferKind.CLIPBOARD),id: fetch.stream)
        let gate = AsyncQueue<Bool>(capacity: 1)
        let task = Task {
            do {
                _ = try await gate.next()
                for offset in stride(from: 0,to: size,by: BulkTransfer.chunkBytes) {
                    try Task.checkCancellation(); guard self.allowed() else { throw PeerRequestException("forbidden") }
                    let end = min(size,offset+BulkTransfer.chunkBytes)
                    try await writer.send(offset: UInt64(offset),data: offer.encoded.subdata(in: offset..<end),last: end == size)
                }
                await offer.fetched?.offer(true)
            } catch { await offer.fetched?.close(error) }
            await writer.close(); self.outbound.removeValue(forKey: fetch.stream)
        }
        outbound[fetch.stream] = task
        do { try await peer.respond(request: frame,message: Fpp.ClipboardMessage(body: .data(.init(size: UInt64(size))))); try await gate.send(true) }
        catch { task.cancel(); throw error }
    }
    public func permissionLost() async { let previous = local; local = nil; lastRemote = nil; fetchJob?.cancel(); for job in outbound.values { job.cancel() }; await previous?.fetched?.close(CancellationError()) }
    public func close() async { closed = true; if let handler { await peer.removeHandler(type: .clipboard,token: handler); self.handler = nil }; await permissionLost(); remoteText.finish(); syncEvents.finish() }
    public nonisolated static func encodeText(_ text: String) -> Data {
        let normalized = text.replacingOccurrences(of: "\r\n",with: "\n").replacingOccurrences(of: "\n",with: "\r\n")+"\0"
        return Data(normalized.utf16.flatMap { [UInt8(truncatingIfNeeded: $0),UInt8($0 >> 8)] })
    }
    public nonisolated static func decodeText(_ bytes: Data) throws -> String {
        guard bytes.count%2 == 0 else { throw WireError.malformed("CF_UNICODETEXT length") }; let bytes = Array(bytes); var units: [UInt16] = []
        for i in stride(from: 0,to: bytes.count,by: 2) { let unit = UInt16(bytes[i]) | UInt16(bytes[i+1]) << 8; if unit == 0 { break }; units.append(unit) }
        return String(decoding: units,as: UTF16.self).replacingOccurrences(of: "\r\n",with: "\n")
    }
}
