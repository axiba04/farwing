import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import FarwingProtocol
import FarwingSessionCore

@MainActor struct FileTransferSheetView: View {
    @ObservedObject var model: SessionViewModel
    @ObservedObject var transfers: SessionTransferManager
    @State private var listing = Fpp.Listing()
    @State private var history: [String] = []
    @State private var loading = false
    @State private var documents = false
    @State private var photos = false
    @State private var requestRevision = 0
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("文件传输").font(.headline); Spacer(); Button { model.setPanel(.none) } label: { Image(systemName: "xmark") }.accessibilityLabel("关闭文件抽屉") }
            HStack {
                Button { documents = true } label: { Label("文件", systemImage: "folder.badge.plus") }
                Button { photos = true } label: { Label("照片 / 视频", systemImage: "photo") }
                Spacer(); if loading || transfers.importing { ProgressView().tint(.white) }
            }.buttonStyle(.bordered).disabled(transfers.importing || !model.session.peer.permissions.contains(Caps.FILES))
            Text("上传到：" + (listing.path.isEmpty ? "远端默认接收目录" : listing.path)).font(.caption).foregroundColor(.gray).lineLimit(2)
            HStack { Button("上一级") { if let previous = history.popLast() { browse(previous, push: false) } }.disabled(history.isEmpty || loading); Button("根目录") { history = []; browse("", push: false) }; Spacer(); Button { browse(listing.path, push: false) } label: { Image(systemName: "arrow.clockwise") } }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if listing.entries.isEmpty && !loading { Text("目录为空或尚未获取").font(.caption).foregroundColor(.gray).padding() }
                    ForEach(Array(listing.entries.enumerated()), id: \.offset) { _, entry in
                        HStack(spacing: 10) {
                            Image(systemName: isDirectory(entry) ? "folder.fill" : "doc").foregroundColor(isDirectory(entry) ? .blue : .gray)
                            Button { if isDirectory(entry) { browse(path(entry), push: true) } else { download(entry) } } label: { VStack(alignment: .leading, spacing: 4) { Text(entry.name).lineLimit(1); if !isDirectory(entry) { Text(ByteCountFormatter.string(fromByteCount: Int64(clamping: entry.size), countStyle: .file)).font(.caption).foregroundColor(.gray) } }.frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(.plain)
                            Button { download(entry) } label: { Image(systemName: "arrow.down.circle") }.accessibilityLabel("下载 " + entry.name)
                        }.padding(10).background(Color.white.opacity(0.05)).cornerRadius(9)
                    }
                    if !transfers.items.isEmpty {
                        Divider(); HStack { Text("传输队列").font(.headline); Spacer(); Button("全部取消") { model.run { await transfers.cancelAll() } }.font(.caption) }
                        ForEach(transfers.items) { item in TransferTile(item: item, retry: { transfers.retry(item.id) }, pause: { transfers.pause(item.id) }, cancel: { model.run { await transfers.cancel(item.id) } }) }
                    }
                }
            }
            Text("下载保存在“文件” App → Farwing → Farwing；关闭此面板不会取消传输。").font(.system(size: 11)).foregroundColor(.gray)
        }.padding(16).background(SessionStyle.panel).cornerRadius(18).foregroundColor(.white).colorScheme(.dark)
            .task { browse("", push: false) }
            .onChange(of: transfers.message) { value in if let value { model.toast(value); transfers.message = nil } }
            .sheet(isPresented: $documents) { DocumentTransferPicker { urls in documents = false; Task { await transfers.upload(urls, to: uploadDirectory) } } }
            .sheet(isPresented: $photos) { PhotoTransferPicker { urls, cleanup in photos = false; Task { await transfers.upload(urls, to: uploadDirectory); if let cleanup { try? FileManager.default.removeItem(at: cleanup) } } } failed: { photos = false; model.toast("无法读取所选照片或视频") } }
    }
    private var uploadDirectory: String { listing.path.isEmpty ? FileTransferEngine.defaultDirectory : listing.path }
    private func isDirectory(_ entry: Fpp.FileEntry) -> Bool { (2...4).contains(entry.kind) }
    private func path(_ entry: Fpp.FileEntry) -> String { remoteEntryPath(entry, directory: listing.path) }
    private func download(_ entry: Fpp.FileEntry) { var entry = entry; entry.path = path(entry); transfers.download(entry) }
    private func browse(_ path: String, push: Bool) {
        guard !loading else { return }; loading = true; requestRevision += 1; let revision = requestRevision, previous = listing.path
        model.run { defer { if requestRevision == revision { loading = false } }; let next = try await transfers.engine.list(path: path); guard requestRevision == revision else { return }; if push { history.append(previous) }; listing = next }
    }
}
@MainActor private struct TransferTile: View {
    let item: SessionTransferItem
    let retry: () -> Void
    let pause: () -> Void
    let cancel: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text(item.name).lineLimit(1); Spacer(); Text(label).font(.caption).foregroundColor(item.state == .failed ? .red : .gray) }
            if let progress = item.progress {
                ProgressView(value: min(Double(progress.transferred)/Double(max(progress.total,1)),1)).tint(.blue)
                Text(ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.transferred), countStyle: .file) + " / " + ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.total), countStyle: .file)).font(.caption).foregroundColor(.gray)
            }
            HStack {
                if !item.preparing { if item.state == .running { Button("暂停", action: pause) } else if item.state == .paused || item.state == .failed { Button(item.state == .paused ? "继续" : "重试", action: retry) } }
                Spacer(); if item.state != .complete && item.state != .cancelled { Button("取消", role: .destructive, action: cancel) }
            }.font(.caption)
        }.padding(12).background(Color.white.opacity(0.06)).cornerRadius(12)
    }
    private var label: String { if item.preparing { return "准备中" }; switch item.state { case .running: return "传输中"; case .paused: return "已暂停"; case .complete: return "已完成"; case .failed: return "失败，可重试"; case .cancelled: return "已取消" } }
}

@MainActor private struct DocumentTransferPicker: UIViewControllerRepresentable {
    let selected: ([URL]) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(selected) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController { let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item, .folder], asCopy: false); picker.allowsMultipleSelection = true; picker.delegate = context.coordinator; return picker }
    func updateUIViewController(_ view: UIDocumentPickerViewController, context: Context) {}
    @MainActor final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let selected: ([URL]) -> Void
        init(_ selected: @escaping ([URL]) -> Void) { self.selected = selected }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { selected(urls) }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { selected([]) }
    }
}

@MainActor private struct PhotoTransferPicker: UIViewControllerRepresentable {
    let selected: ([URL], URL?) -> Void
    let failed: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(selected: selected, failed: failed) }
    func makeUIViewController(context: Context) -> PHPickerViewController { var configuration = PHPickerConfiguration(); configuration.filter = .any(of: [.images, .videos]); configuration.selectionLimit = 20; configuration.preferredAssetRepresentationMode = .current; let picker = PHPickerViewController(configuration: configuration); picker.delegate = context.coordinator; return picker }
    func updateUIViewController(_ view: PHPickerViewController, context: Context) {}
    @MainActor final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let selected: ([URL], URL?) -> Void
        let failed: () -> Void
        init(selected: @escaping ([URL], URL?) -> Void, failed: @escaping () -> Void) { self.selected = selected; self.failed = failed }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            guard !results.isEmpty else { selected([], nil); return }
            picker.view.isUserInteractionEnabled = false
            let staging = FileManager.default.temporaryDirectory.appendingPathComponent("farwing-photos/" + UUID().uuidString, isDirectory: true)
            Task {
                do {
                    try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
                    var urls: [URL] = []
                    for (index, result) in results.enumerated() { urls.append(try await Self.copy(result.itemProvider, directory: staging, index: index)) }
                    selected(urls, staging)
                } catch { try? FileManager.default.removeItem(at: staging); failed() }
            }
        }
        nonisolated private static func copy(_ provider: NSItemProvider, directory: URL, index: Int) async throws -> URL {
            let type = provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier) ? UTType.movie.identifier : UTType.image.identifier
            return try await withCheckedThrowingContinuation { continuation in
                provider.loadFileRepresentation(forTypeIdentifier: type) { url, error in
                    do {
                        if let error { throw error }; guard let url else { throw OperationError.unavailable }
                        let proposed = provider.suggestedName ?? "媒体", base = (try? FileResume.safeName(proposed)) ?? "媒体"
                        let suffix = url.pathExtension.isEmpty ? "" : "." + url.pathExtension
                        let name = "\(index+1)-" + (base.hasSuffix(suffix) ? base : base + suffix), target = directory.appendingPathComponent(name)
                        // The provider URL is valid only during this callback; copy before resuming.
                        try FileManager.default.copyItem(at: url, to: target); continuation.resume(returning: target)
                    } catch { continuation.resume(throwing: error) }
                }
            }
        }
    }
}
