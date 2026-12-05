import Foundation
import FarwingProtocol

/// App-private resumable storage. Symlinks and paths overlapping a partial file are rejected.
public final class FileDownloadTarget: DownloadTarget, @unchecked Sendable {
    private let root: URL, overwrite: Bool, lock = NSRecursiveLock()
    private var destinations: [URL] = [], partials: [URL] = [], current: FileHandle?, index = -1
    public init(directory: URL, overwrite: Bool = false) throws {
        guard directory.isFileURL else { throw WireError.malformed("download directory") }
        root = directory.standardizedFileURL.resolvingSymlinksInPath(); self.overwrite = overwrite
        try FileManager.default.createDirectory(at: root,withIntermediateDirectories: true)
    }
    public func plans(_ manifest: Fpp.Manifest) throws -> [Fpp.ItemPlan] {
        lock.lock(); defer { lock.unlock() }; guard current == nil,index == -1 else { throw OperationError.unavailable }
        let base = manifest.folder.isEmpty ? root : try checked(root.appendingPathComponent(FileResume.safeName(manifest.folder)))
        destinations = try manifest.items.map { try checked(base.appendingPathComponent(FileResume.safeRelative($0.path))) }
        partials = try destinations.map { try checked($0.deletingLastPathComponent().appendingPathComponent("."+$0.lastPathComponent+".farwing-part")) }
        guard Set(destinations).isDisjoint(with: partials) else { throw WireError.malformed("manifest overlaps partial file") }
        return try manifest.items.enumerated().map { i,item in
            if FileManager.default.fileExists(atPath: destinations[i].path) && !item.dir && !overwrite { return .init(skip: true) }
            let info = try? FileManager.default.attributesOfItem(atPath: partials[i].path)
            let offset = (info?[.size] as? NSNumber)?.uint64Value ?? 0
            guard !item.dir,info?[.type] as? FileAttributeType == .typeRegular,offset <= item.size else { return .init() }
            let partial = partials[i]
            let hash = try FileResume.tail(reader: { at,count in let file = try FileHandle(forReadingFrom: partial); defer { try? file.close() }; try file.seek(toOffset: at); return try file.read(upToCount: count) ?? Data() },offset: offset)
            return .init(offset: offset,tailSha256: hash)
        }
    }
    public func begin(entry: Int,item: Fpp.FileItem,offset: UInt64) throws {
        lock.lock(); defer { lock.unlock() }; guard current == nil,index == -1,destinations.indices.contains(entry) else { throw OperationError.unavailable }
        let destination = try checked(destinations[entry])
        if item.dir { try FileManager.default.createDirectory(at: destination,withIntermediateDirectories: true) }
        else {
            try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),withIntermediateDirectories: true)
            let partial = try checked(partials[entry])
            if !FileManager.default.fileExists(atPath: partial.path) { guard FileManager.default.createFile(atPath: partial.path,contents: nil) else { throw OperationError.unavailable } }
            let file = try FileHandle(forUpdating: partial)
            do { let size = try file.seekToEnd(); guard offset <= size else { throw WireError.malformed("local resume offset") }; try file.truncate(atOffset: offset); try file.seek(toOffset: offset); current = file }
            catch { try? file.close(); throw error }
        }
        index = entry
    }
    public func write(_ bytes: Data) throws { lock.lock(); defer { lock.unlock() }; guard let current else { throw OperationError.unavailable }; try current.write(contentsOf: bytes) }
    public func finish() throws {
        lock.lock(); defer { lock.unlock() }; guard index >= 0 else { throw OperationError.unavailable }
        if let file = current {
            try file.synchronize(); try file.close(); current = nil
            let source = try checked(partials[index]), destination = try checked(destinations[index])
            if overwrite && FileManager.default.fileExists(atPath: destination.path) { _ = try FileManager.default.replaceItemAt(destination,withItemAt: source) }
            else { try FileManager.default.moveItem(at: source,to: destination) }
        }; index = -1
    }
    public func abort(discard: Bool) throws {
        lock.lock(); defer { lock.unlock() }; try? current?.close(); current = nil; index = -1
        if discard { for partial in partials { let path = try checked(partial); if FileManager.default.fileExists(atPath: path.path) { try FileManager.default.removeItem(at: path) } } }
    }
    private func checked(_ file: URL) throws -> URL {
        let absolute = file.standardizedFileURL, canonical = absolute.resolvingSymlinksInPath(), prefix = root.path.hasSuffix("/") ? root.path : root.path+"/"
        guard absolute.path == canonical.path,canonical.path.hasPrefix(prefix),canonical.path != root.path else { throw WireError.malformed("download path escapes root or follows symlink") }; return canonical
    }
    deinit { try? current?.close() }
}
