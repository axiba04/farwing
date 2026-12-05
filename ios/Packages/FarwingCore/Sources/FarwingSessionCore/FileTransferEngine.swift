import Foundation
import FarwingProtocol

public typealias FileRead = @Sendable (_ offset: UInt64,_ length: Int) throws -> Data
public struct UploadSource: Sendable {
    public let item: Fpp.FileItem, reader: FileRead?
    public init(item: Fpp.FileItem, reader: FileRead? = nil) throws {
        guard item.dir == (reader == nil), !item.dir || item.size == 0 else { throw WireError.malformed("upload source") }; self.item = item; self.reader = reader
    }
    public static func from(file: URL, relativePath: String? = nil) throws -> Self {
        let info = try FileManager.default.attributesOfItem(atPath: file.path)
        let size = (info[.size] as? NSNumber)?.uint64Value ?? 0, modified = info[.modificationDate] as? Date ?? .distantPast
        if info[.type] as? FileAttributeType == .typeDirectory { return try Self(item: .init(path: relativePath ?? file.lastPathComponent,dir: true)) }
        let timestamp = max(0,modified.timeIntervalSince1970)*1_000_000_000
        guard timestamp < Double(UInt64.max) else { throw WireError.malformed("file timestamp") }
        return try Self(item: .init(path: relativePath ?? file.lastPathComponent,size: size,mtimeNs: UInt64(timestamp))) { offset,length in
            let current = try FileManager.default.attributesOfItem(atPath: file.path)
            guard (current[.size] as? NSNumber)?.uint64Value == size,current[.modificationDate] as? Date == modified else { throw PeerRequestException("changed") }
            let handle = try FileHandle(forReadingFrom: file); defer { try? handle.close() }; try handle.seek(toOffset: offset)
            let bytes = try handle.read(upToCount: length) ?? Data(); guard bytes.count == length else { throw WireError.malformed("upload source shortened") }; return bytes
        }
    }
}
public protocol DownloadTarget: Sendable {
    func plans(_ manifest: Fpp.Manifest) throws -> [Fpp.ItemPlan]
    func begin(entry: Int,item: Fpp.FileItem,offset: UInt64) throws
    func write(_ bytes: Data) throws
    func finish() throws
    func abort(discard: Bool) throws
}
public enum FileResume {
    public static let tailBytes = 1024*1024
    public static func tail(reader: FileRead,offset: UInt64) throws -> Data {
        if offset == 0 { return Data() }; let count = Int(min(offset,UInt64(tailBytes))), bytes = try reader(offset-UInt64(count),count)
        guard bytes.count == count else { throw WireError.malformed("local file length") }; return FarwingCrypto.sha256(bytes)
    }
    public static func confirmed(source: UploadSource,plan: Fpp.ItemPlan) throws -> UInt64 {
        guard let reader = source.reader,!plan.skip,plan.offset > 0,plan.offset <= source.item.size,plan.offset <= UInt64(Int64.max),plan.tailSha256.count == 32 else { return 0 }
        let expected = try tail(reader: reader,offset: plan.offset); var diff: UInt8 = 0; for (a,b) in zip(expected,plan.tailSha256) { diff |= a ^ b }; return diff == 0 ? plan.offset : 0
    }
    public static func safeRelative(_ path: String) throws -> String {
        let pieces = path.replacingOccurrences(of: "\\",with: "/").components(separatedBy: "/")
        guard pieces.allSatisfy({ part in !part.isEmpty && part != "." && part != ".." && part.utf16.count <= 255 && !part.hasSuffix(".") && !part.hasSuffix(" ") && !part.unicodeScalars.contains { $0.value < 32 || ":<>|\"?*".unicodeScalars.contains($0) } }) else { throw WireError.malformed("unsafe relative file path") }
        return pieces.joined(separator: "/")
    }
    public static func safeName(_ name: String) throws -> String { let value = try safeRelative(name); guard !value.contains("/") else { throw WireError.malformed("file name") }; return value }
}
public enum TransferDirection: Sendable { case upload, download }
public enum TransferState: Sendable { case running, paused, complete, failed, cancelled }
public struct TransferProgress: Equatable, Sendable {
    public var id: UInt32, direction: TransferDirection, name: String, transferred: UInt64, total: UInt64, state: TransferState, error: String?
    public init(id: UInt32,direction: TransferDirection,name: String,transferred: UInt64 = 0,total: UInt64 = 0,state: TransferState = .running,error: String? = nil) {
        self.id = id; self.direction = direction; self.name = name; self.transferred = transferred; self.total = total; self.state = state; self.error = error
    }
}
public struct FileTransferHandle: Sendable { public let id: UInt32, resumeKey: String, completion: Task<Void,Error> }
public actor FileTransferEngine {
    public static let rootPath = "", defaultDirectory = ":/Default", maxEntries = 100_000, maxTransfers = 8, readAhead = 2*1024*1024
    public nonisolated let progress = EventStream<[UInt32:TransferProgress]>(initial: [:])
    private struct Operation: Sendable {
        let key: String, completions = AsyncQueue<Fpp.ItemDone>(capacity: 128)
        var task: Task<Void,Error>?, discard = false, stopped = TransferState.cancelled, target: (any DownloadTarget)?
    }
    private let peer: any PeerMessages, bulk: BulkTransfer, allowed: @Sendable () -> Bool
    private var operations: [UInt32:Operation] = [:], entries: [UInt32:TransferProgress] = [:], handler: UUID?, closed = false
    public init(peer: any PeerMessages,bulk: BulkTransfer,allowed: @escaping @Sendable () -> Bool = { true }) { self.peer = peer; self.bulk = bulk; self.allowed = allowed }
    public func start() async throws { guard handler == nil,!closed else { return }; handler = try await peer.on(type: .file) { [weak self] frame in try await self?.receive(frame) } }
    private func receive(_ frame: FppFrame) async throws {
        guard case .itemDone(let item) = try Fpp.FileMessage.decode(frame.body).body else { try await peer.reject(request: frame,code: "unsupported"); return }
        guard let op = operations[item.transfer] else { return }
        if !item.error.isEmpty { await op.completions.close(PeerRequestException("file",reason: item.error)) }
        else if entries[item.transfer]?.direction == .upload { try await op.completions.send(item) }
    }
    public func list(path: String = rootPath) async throws -> Fpp.Listing { guard case .listing(let value) = try await call(.list(.init(path: path))) else { throw WireError.malformed("FILE listing") }; return value }
    public func mkdir(parent: String,name: String) async throws -> Fpp.Done { try await done(.makeDir(.init(parent: parent,name: FileResume.safeName(name)))) }
    public func rename(path: String,name: String) async throws -> Fpp.Done { try await done(.rename(.init(path: path,name: FileResume.safeName(name)))) }
    public func delete(path: String,recursive: Bool = false) async throws -> Fpp.Done { try await done(.remove(.init(path: path,recursive: recursive))) }
    public func exists(directory: String,names: [String]) async throws -> Fpp.Existing { guard case .existing(let value) = try await call(.exists(.init(dir: directory,names: names.map(FileResume.safeName)))) else { throw WireError.malformed("FILE exists") }; return value }
    private func done(_ body: Fpp.FileBody) async throws -> Fpp.Done { guard case .done(let value) = try await call(body) else { throw WireError.malformed("FILE done") }; return value }
    public func upload(directory: String,sources: [UploadSource],folder: String = "",conflict: Int32 = 2,resumeKey: String = UUID().uuidString.lowercased()) async throws -> FileTransferHandle {
        guard sources.count <= Self.maxEntries, !sources.isEmpty || !folder.isEmpty,(1...3).contains(conflict) else { throw WireError.malformed("upload request") }
        let items = try sources.map { source -> Fpp.FileItem in var item = source.item; item.path = try FileResume.safeRelative(item.path); return item }; try Self.validateItems(items)
        let root = folder.isEmpty ? "" : try FileResume.safeName(folder)
        return try await launch(direction: .upload,name: root.isEmpty ? items[0].path : root,key: resumeKey) { id in try await self.runUpload(id,directory,sources,items,root,conflict,resumeKey) }
    }
    private func runUpload(_ id: UInt32,_ directory: String,_ sources: [UploadSource],_ items: [Fpp.FileItem],_ folder: String,_ conflict: Int32,_ resumeKey: String) async throws {
        setTotal(id,try Self.total(items)); let writer = try await bulk.writer(kind: Int32(TransferKind.FILE),id: id)
        do {
            guard case .plan(let plan) = try await call(.upload(.init(transfer: id,dir: directory,folder: folder,items: items,conflict: conflict,key: resumeKey))),plan.transfer == id,plan.items.count == items.count else { throw WireError.malformed("upload plan") }
            let offsets = try zip(sources,plan.items).map { try FileResume.confirmed(source: $0.0,plan: $0.1) }
            guard let queue = operations[id]?.completions else { throw OperationError.closed }
            let pending = Set(items.indices.filter { !plan.items[$0].skip })
            try await withThrowingTaskGroup(of: Bool.self) { group in
                group.addTask { try await Self.awaitItems(pending,queue); return false }
                group.addTask { try await self.sendUpload(id,items,sources,plan,offsets,writer); return true }
                defer { group.cancelAll() }
                var sent = false, acknowledged = false
                while true {
                    guard let event = try await group.next() else { break }
                    if event {
                        sent = true
                        group.addTask { try await sleepMilliseconds(60_000); throw OperationError.timeout }
                    } else { acknowledged = true }
                    if sent && acknowledged { break }
                }
            }
            await writer.close()
        } catch { await writer.close(); throw error }
    }
    private nonisolated static func awaitItems(_ expected: Set<Int>,_ queue: AsyncQueue<Fpp.ItemDone>) async throws {
        var pending = expected
        while !pending.isEmpty { let done = try await queue.next(timeoutMs: nil); guard pending.remove(Int(done.entry)) != nil else { throw WireError.malformed("unexpected upload completion") } }
    }
    private func sendUpload(_ id: UInt32,_ items: [Fpp.FileItem],_ sources: [UploadSource],_ plan: Fpp.Plan,_ offsets: [UInt64],_ writer: BulkTransfer.Writer) async throws {
        _ = try await done(.uploadStart(.init(transfer: id,offsets: offsets)))
        for index in items.indices {
            let item = items[index]; if plan.items[index].skip { advance(id,item.size); continue }
            var offset = offsets[index], readAt = offset, block = Data(); advance(id,offset)
            repeat {
                try Task.checkCancellation(); try requireAccess()
                let end = offset+min(item.size-offset,UInt64(BulkTransfer.chunkBytes))
                if end > readAt+UInt64(block.count) {
                    readAt = offset; let length = Int(min(item.size-readAt,UInt64(Self.readAhead)))
                    guard let reader = sources[index].reader else { throw WireError.malformed("upload reader") }; block = try reader(readAt,length)
                    guard block.count == length else { throw WireError.malformed("upload source shortened") }
                }
                let start = Int(offset-readAt), bytes = block.subdata(in: start..<start+Int(end-offset))
                try await writer.send(offset: offset,data: bytes,last: end == item.size,entry: UInt32(index)); offset = end; advance(id,UInt64(bytes.count))
            } while offset < item.size
        }
    }
    public func download(paths: [String],target: any DownloadTarget,resumeKey: String = UUID().uuidString.lowercased(),window: Int = BulkTransfer.initialWindow) async throws -> FileTransferHandle {
        guard !paths.isEmpty,paths.count <= Self.maxEntries else { throw WireError.malformed("download paths") }
        let name = paths[0].replacingOccurrences(of: "\\",with: "/").split(separator: "/").last.map(String.init) ?? ""
        return try await launch(direction: .download,name: name,key: resumeKey,target: target) { id in try await self.runDownload(id,paths,target,resumeKey,window) }
    }
    private func runDownload(_ id: UInt32,_ paths: [String],_ target: any DownloadTarget,_ resumeKey: String,_ window: Int) async throws {
        let reader = try await bulk.reader(kind: Int32(TransferKind.FILE),id: id,window: window)
        do {
            guard case .manifest(var manifest) = try await call(.download(.init(transfer: id,paths: paths,key: resumeKey))),manifest.transfer == id else { throw WireError.malformed("download manifest") }
            manifest.items = try manifest.items.map { var item = $0; item.path = try FileResume.safeRelative(item.path); return item }; try Self.validateItems(manifest.items)
            manifest.folder = manifest.folder.isEmpty ? "" : try FileResume.safeName(manifest.folder); setTotal(id,try Self.total(manifest.items))
            let plans = try target.plans(manifest)
            guard plans.count == manifest.items.count,zip(plans,manifest.items).allSatisfy({ $0.0.offset <= $0.1.size && ($0.0.offset == 0 || $0.0.tailSha256.count == 32) }) else { throw WireError.malformed("download plan") }
            guard case .accepted(let accepted) = try await call(.downloadStart(.init(transfer: id,items: plans))),accepted.offsets.count == manifest.items.count else { throw WireError.malformed("download offsets") }
            guard let queue = operations[id]?.completions else { throw OperationError.closed }
            for (index,item) in manifest.items.enumerated() {
                try Task.checkCancellation(); if plans[index].skip { advance(id,item.size); continue }; var offset = accepted.offsets[index]
                guard offset == 0 || offset == plans[index].offset else { throw WireError.malformed("accepted resume offset") }; try target.begin(entry: index,item: item,offset: offset); advance(id,offset)
                while true {
                    let chunk = try await withThrowingTaskGroup(of: Fpp.TransferChunk.self) { group in
                        group.addTask { try await reader.next() }; group.addTask { _ = try await queue.next(); throw WireError.malformed("unexpected download completion") }
                        defer { group.cancelAll() }; return try await group.next()!
                    }
                    try requireAccess()
                    guard chunk.entry == UInt32(index),chunk.offset == offset,UInt64(chunk.data.count) <= item.size-offset,!chunk.data.isEmpty || chunk.last else { throw WireError.malformed("download chunk") }
                    offset += UInt64(chunk.data.count); guard chunk.last == (offset == item.size) else { throw WireError.malformed("download final chunk") }
                    if !chunk.data.isEmpty { try target.write(chunk.data) }; if chunk.last { try target.finish() }
                    try await reader.delivered(chunk.data.count,last: chunk.last && index == manifest.items.count-1); advance(id,UInt64(chunk.data.count)); if chunk.last { break }
                }
            }
            await reader.close()
        } catch { await reader.close(); try? target.abort(discard: operations[id]?.discard ?? false); throw error }
    }
    private func launch(direction: TransferDirection,name: String,key: String,target: (any DownloadTarget)? = nil,action: @escaping @Sendable (UInt32) async throws -> Void) async throws -> FileTransferHandle {
        try requireAccess(); guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw WireError.malformed("resume key") }
        let id = await peer.nextId(); try requireAccess()
        guard entries.values.filter({ $0.state == .running }).count < Self.maxTransfers else { throw OperationError.overflow }
        for (old,op) in Array(operations) where op.key == key && entries[old]?.state != .running { operations.removeValue(forKey: old) }
        guard !operations.values.contains(where: { $0.key == key }) else { throw PeerRequestException("busy") }
        operations[id] = Operation(key: key,target: target); entries[id] = TransferProgress(id: id,direction: direction,name: name); progress.emit(entries)
        let task = Task {
            do { try Task.checkCancellation(); try await action(id); try Task.checkCancellation(); self.setState(id,.complete,nil); await self.finish(id) }
            catch { await self.failed(id,error); throw error }
        }
        operations[id]?.task = task; return FileTransferHandle(id: id,resumeKey: key,completion: task)
    }
    private func failed(_ id: UInt32,_ error: Error) async {
        guard let op = operations[id] else { return }
        let state = error is CancellationError ? op.stopped : TransferState.failed
        setState(id,state,state == .paused ? nil : Self.errorReason(error)); try? op.target?.abort(discard: op.discard)
        await notifyCancel(id,op); await finish(id)
    }
    private func notifyCancel(_ id: UInt32,_ op: Operation) async {
        let peer = peer
        let task = Task { _ = try? await peer.request(type: .file,message: Fpp.FileMessage(body: .cancel(.init(transfer: id,key: op.key,discard: op.discard))),timeoutMs: 1000) }
        _ = await task.result
    }
    private func finish(_ id: UInt32) async {
        let queue = operations[id]?.completions
        if entries[id]?.state != .paused && entries[id]?.state != .failed { operations.removeValue(forKey: id) }
        let old = entries.filter { $0.value.state == .complete || $0.value.state == .cancelled }.keys.sorted()
        for key in old.dropLast(100) { entries.removeValue(forKey: key) }; progress.emit(entries); await queue?.close()
    }
    public func pause(_ id: UInt32) { guard entries[id]?.state == .running else { return }; operations[id]?.discard = false; operations[id]?.stopped = .paused; operations[id]?.task?.cancel() }
    public func cancel(_ id: UInt32,discard: Bool = false) async {
        guard operations[id] != nil else { return }; operations[id]?.discard = discard; operations[id]?.stopped = .cancelled
        if entries[id]?.state == .running { operations[id]?.task?.cancel() }
        else if let op = operations[id] {
            setState(id,.cancelled,nil); op.task?.cancel(); _ = await op.task?.result; try? op.target?.abort(discard: discard); await notifyCancel(id,op); operations.removeValue(forKey: id)
        }
    }
    public func cancelAll(discard: Bool = false) async { for id in Array(operations.keys) { await cancel(id,discard: discard) } }
    public func close() async {
        closed = true; if let handler { await peer.removeHandler(type: .file,token: handler); self.handler = nil }
        let tasks = operations.values.compactMap(\.task); await cancelAll(); for task in tasks { _ = await task.result }; progress.finish()
    }
    private func requireAccess() throws { guard !closed else { throw OperationError.closed }; guard allowed() else { throw PeerRequestException("forbidden",reason: "denied") } }
    private func call(_ body: Fpp.FileBody) async throws -> Fpp.FileBody {
        try requireAccess(); let response = try await peer.request(type: .file,message: Fpp.FileMessage(body: body),timeoutMs: 60_000)
        guard let value = try Fpp.FileMessage.decode(response).body else { throw WireError.malformed("empty FILE response") }; return value
    }
    private func setTotal(_ id: UInt32,_ total: UInt64) { entries[id]?.total = total; progress.emit(entries) }
    private func advance(_ id: UInt32,_ amount: UInt64) { if let value = entries[id],UInt64.max-value.transferred >= amount { entries[id]?.transferred = value.transferred+amount }; progress.emit(entries) }
    private func setState(_ id: UInt32,_ state: TransferState,_ error: String?) { entries[id]?.state = state; entries[id]?.error = error; progress.emit(entries) }
    public static func validateItems(_ items: [Fpp.FileItem]) throws {
        guard items.count <= maxEntries,items.allSatisfy({ $0.size <= UInt64(Int64.max) && (!$0.dir || $0.size == 0) }),Set(items.map { $0.path.lowercased() }).count == items.count else { throw WireError.malformed("file manifest entries") }
    }
    public static func total(_ items: [Fpp.FileItem]) throws -> UInt64 { try items.reduce(0) { sum,item in guard UInt64.max-sum >= item.size else { throw WireError.limit("file total") }; return sum+item.size } }
    public static func childPath(listingPath: String,entry: Fpp.FileEntry) -> String {
        if !entry.path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return entry.path }; return listingPath+(listingPath.hasSuffix("\\") || listingPath.hasSuffix("/") ? "" : "\\")+entry.name
    }
    public static func errorReason(_ error: Error) -> String {
        if error is CancellationError { return "已取消" }; if error as? OperationError == .timeout { return "请求超时" }
        let labels = ["denied":"无访问权限","forbidden":"无访问权限","not_allowed":"无访问权限","not_found":"目录或文件不存在","exists":"同名文件已存在","no_space":"磁盘空间不足","busy":"文件正被占用","changed":"目标路径已变化","cancelled":"已取消","timeout":"请求超时","io":"读写失败","internal":"读写失败","bad_request":"文件请求无效","protocol":"文件请求无效","unsupported":"对端不支持此文件操作","unavailable":"文件传输通道不可用","channel_closed":"文件传输通道不可用","channel_unavailable":"文件传输通道不可用"]
        if let peer = error as? PeerRequestException { return labels[peer.reason.lowercased()] ?? labels[peer.code.lowercased()] ?? "对端请求失败" }; return "读写失败"
    }
}
