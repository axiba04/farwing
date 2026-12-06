import Foundation
import Combine
import UIKit
import FarwingProtocol
import FarwingSessionCore

struct SessionTransferItem: Identifiable {
    let id: UUID
    var engineId: UInt32?
    var direction: TransferDirection = .upload
    var name: String
    var progress: TransferProgress?
    var preparing = true
    var publishingError: String?
    var state: TransferState { progress?.state ?? (publishingError == nil ? .running : .failed) }
}
@MainActor final class SessionTransferManager: ObservableObject {
    @Published private(set) var items: [SessionTransferItem] = []
    @Published private(set) var importing = false
    @Published var message: String?
    let engine: FileTransferEngine
    var activeCount: Int { items.filter { $0.preparing || $0.state == .running }.count + (importing ? 1 : 0) }
    private struct Resume {
        let directory: URL
        let key: String
        let remote: String
        let upload: Bool
        var sources: [UploadSource]
    }
    private var metadata: [UUID: Resume] = [:]
    private var jobs: [UUID: Task<Void, Never>] = [:]
    private var observation: Task<Void, Never>?
    private var closed = false
    private var background = UIBackgroundTaskIdentifier.invalid
    init(_ engine: FileTransferEngine) {
        self.engine = engine
        observation = Task { [weak self] in for await progress in engine.progress.stream() {
            guard let self else { return }
            for index in self.items.indices { if let id = self.items[index].engineId, let value = progress[id] { self.items[index].progress = value } }
            self.finishBackgroundIfIdle()
        } }
    }
    func upload(_ urls: [URL], to directory: String) async {
        guard !closed, !importing, !urls.isEmpty else { return }; importing = true
        defer { importing = false }
        let staging = FileManager.default.temporaryDirectory.appendingPathComponent("farwing-upload/" + UUID().uuidString, isDirectory: true)
        do {
            let sources = try await Task.detached { try Self.stage(urls, directory: staging) }.value
            guard !closed else { try? FileManager.default.removeItem(at: staging); return }
            let id = UUID(); metadata[id] = Resume(directory: staging, key: UUID().uuidString.lowercased(), remote: directory, upload: true, sources: sources)
            items.append(.init(id: id, direction: .upload, name: sources.first?.item.path ?? "文件")); launch(id)
        } catch { try? FileManager.default.removeItem(at: staging); message = "读取文件失败，请检查文件访问权限或可用空间" }
    }
    nonisolated private static func stage(_ urls: [URL], directory: URL) throws -> [UploadSource] {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var sources: [UploadSource] = [], names = Set<String>()
        for url in urls {
            let access = url.startAccessingSecurityScopedResource(); defer { if access { url.stopAccessingSecurityScopedResource() } }
            let name = try FileResume.safeName(url.lastPathComponent)
            guard names.insert(name).inserted else { throw WireError.malformed("duplicate selected filename") }
            let destination = directory.appendingPathComponent(name)
            var coordinationError: NSError?, copyError: Error?
            NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: &coordinationError) { readable in
                do {
                    let values = try readable.resourceValues(forKeys: [.isSymbolicLinkKey])
                    guard values.isSymbolicLink != true else { throw WireError.malformed("symbolic link upload") }
                    try FileManager.default.copyItem(at: readable, to: destination)
                } catch { copyError = error }
            }
            if let error = coordinationError { throw error }
            if let error = copyError { throw error }
            let values = try destination.resourceValues(forKeys: [.isDirectoryKey])
            sources.append(try UploadSource.from(file: destination))
            if values.isDirectory == true, let enumerator = FileManager.default.enumerator(at: destination, includingPropertiesForKeys: [.isSymbolicLinkKey], options: []) {
                for case let child as URL in enumerator {
                    try Task.checkCancellation()
                    guard sources.count < FileTransferEngine.maxEntries, try child.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink != true else { throw WireError.limit("upload tree") }
                    let relative = String(child.path.dropFirst(directory.path.count + 1))
                    sources.append(try UploadSource.from(file: child, relativePath: relative))
                }
            }
        }; return sources
    }
    func download(_ entry: Fpp.FileEntry) {
        guard !closed else { return }
        if let old = items.first(where: { metadata[$0.id]?.remote == entry.path && metadata[$0.id]?.upload == false && $0.state != .complete && $0.state != .cancelled }) {
            if old.state == .running { message = "该项目正在下载" } else { retry(old.id) }; return
        }
        do {
            let id = UUID(), directory = try PreferencesStore.downloadsDirectory().appendingPathComponent("下载-" + String(id.uuidString.prefix(8)), isDirectory: true)
            metadata[id] = Resume(directory: directory, key: UUID().uuidString.lowercased(), remote: entry.path, upload: false, sources: [])
            items.append(.init(id: id, direction: .download, name: entry.name)); launch(id)
        } catch { message = "无法创建下载目录" }
    }
    private func launch(_ id: UUID) {
        guard !closed, jobs[id] == nil, let resume = metadata[id], let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].preparing = true; items[index].publishingError = nil
        jobs[id] = Task { [weak self] in
            guard let self else { return }
            defer { jobs[id] = nil; if let index = items.firstIndex(where: { $0.id == id }) { items[index].preparing = false }; finishBackgroundIfIdle() }
            do {
                let handle: FileTransferHandle
                if resume.upload { handle = try await engine.upload(directory: resume.remote, sources: resume.sources, resumeKey: resume.key) }
                else { handle = try await engine.download(paths: [resume.remote], target: FileDownloadTarget(directory: resume.directory), resumeKey: resume.key) }
                guard !closed, !Task.isCancelled else { await engine.cancel(handle.id, discard: true); return }
                if let index = items.firstIndex(where: { $0.id == id }) { items[index].engineId = handle.id; items[index].preparing = false; items[index].progress = engine.progress.value?[handle.id] }
                try await handle.completion.value
                if resume.upload { try? FileManager.default.removeItem(at: resume.directory) }
                metadata[id] = nil
                if !resume.upload { message = "下载完成，文件已保存到“文件” App 的 Farwing 目录" }
            } catch {
                if let index = items.firstIndex(where: { $0.id == id }), items[index].engineId == nil { items[index].publishingError = "传输未能启动，请重试" }
            }
        }
    }
    func retry(_ id: UUID) { guard jobs[id] == nil else { return }; launch(id) }
    func pause(_ id: UUID) { guard let engineId = items.first(where: { $0.id == id })?.engineId else { return }; Task { await engine.pause(engineId) } }
    func cancel(_ id: UUID) async {
        jobs[id]?.cancel()
        if let engineId = items.first(where: { $0.id == id })?.engineId { await engine.cancel(engineId, discard: true) }
        await jobs[id]?.value
        if let resume = metadata.removeValue(forKey: id), resume.upload { try? FileManager.default.removeItem(at: resume.directory) }
        if let index = items.firstIndex(where: { $0.id == id }) { items[index].preparing = false; items[index].progress = TransferProgress(id: items[index].engineId ?? 0, direction: items[index].direction, name: items[index].name, state: .cancelled); items[index].publishingError = nil }
    }
    func cancelAll() async { for id in items.map(\.id) where metadata[id] != nil { await cancel(id) } }
    func allowBackground() {
        guard background == .invalid, activeCount > 0 else { return }
        background = UIApplication.shared.beginBackgroundTask(withName: "Farwing 文件传输") { [weak self] in Task { @MainActor in
            guard let self else { return }; for item in self.items { self.pause(item.id) }; self.message = "系统后台时间已结束，传输已暂停；回到 Farwing 可继续"; self.endBackground()
        } }
    }
    private func finishBackgroundIfIdle() { if activeCount == 0 { endBackground() } }
    private func endBackground() { if background != .invalid { UIApplication.shared.endBackgroundTask(background); background = .invalid } }
    func dispose() async { guard !closed else { return }; closed = true; await cancelAll(); observation?.cancel(); observation = nil; endBackground() }
    deinit { observation?.cancel(); jobs.values.forEach { $0.cancel() } }
}
