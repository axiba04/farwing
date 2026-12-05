import SwiftUI
import QuickLook

struct ReceivedFile: Identifiable, Sendable { var id: URL { url }; let url: URL, name: String, size: Int64, modified: Date }
func receivedFiles(in root: URL) throws -> [ReceivedFile] {
    let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey]
    guard let entries = FileManager.default.enumerator(at: root, includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles]) else { return [] }
    var files: [ReceivedFile] = []
    for case let url as URL in entries {
        let values = try url.resourceValues(forKeys: keys)
        if values.isSymbolicLink == true { entries.skipDescendants(); continue }
        guard values.isRegularFile == true, !url.lastPathComponent.hasSuffix(".farwing-part") else { continue }
        files.append(ReceivedFile(url: url, name: String(url.path.dropFirst(root.path.count + 1)), size: Int64(values.fileSize ?? 0), modified: values.contentModificationDate ?? .distantPast))
    }
    return files.sorted { $0.modified > $1.modified }
}
@MainActor struct DownloadsView: View {
    @EnvironmentObject private var app: AppContainer
    @State private var files: [ReceivedFile] = []
    @State private var preview: ReceivedFile?
    var body: some View {
        Page {
            Text("在“文件” App → 我的 iPhone/iPad → Farwing → Farwing 中也可以访问这些文件。").font(.caption).foregroundColor(FarwingTheme.secondary)
            if files.isEmpty { EmptyPanel(title: "没有已接收文件", detail: "下载完成的文件将保存在 Documents/Farwing。", symbol: "folder") }
            ForEach(files) { file in
                SoftCard { HStack(spacing: 0) {
                    Button { preview = file } label: { InfoRow(title: file.name, symbol: "doc", subtitle: ByteCountFormatter.string(fromByteCount: file.size, countStyle: .file), chevron: false) }.buttonStyle(.plain)
                    ShareLink(item: file.url) { Image(systemName: "square.and.arrow.up").padding(18) }.accessibilityLabel("分享 \(file.name)")
                } }
            }
        }.subpage("已接收文件").task { await refresh() }.refreshable { await refresh() }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { Task { await refresh() } } label: { Image(systemName: "arrow.clockwise") }.accessibilityLabel("刷新") } }
        .sheet(item: $preview) { file in FilePreview(url: file.url) }
    }
    private func refresh() async {
        await app.run {
            let root = try PreferencesStore.downloadsDirectory()
            files = try await Task.detached { try receivedFiles(in: root) }.value
        }
    }
}
@MainActor struct FilePreview: UIViewControllerRepresentable {
    let url: URL
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(_ url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
    func makeCoordinator() -> Coordinator { Coordinator(url) }
    func makeUIViewController(context: Context) -> QLPreviewController { let controller = QLPreviewController(); controller.dataSource = context.coordinator; return controller }
    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}
}
