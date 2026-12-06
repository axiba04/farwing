import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import FarwingProtocol
import FarwingSessionCore

@MainActor struct FileTransferSheetView: View {
    @ObservedObject var model: SessionViewModel
    @ObservedObject var transfers: SessionTransferManager
    @State private var browsing = false
    @State private var listing = Fpp.Listing()
    @State private var history: [String] = []
    @State private var loading = false
    @State private var documents = false
    @State private var photos = false
    @State private var uploadTarget = FileTransferEngine.defaultDirectory
    @State private var defaultRemotePath: String?
    @State private var creatingFolder = false
    @State private var newFolderName = ""
    @State private var requestRevision = 0

    private let surface = SessionStyle.color(0xFFF2F4F8)
    private let ink = SessionStyle.color(0xFF1D232C)
    private let muted = SessionStyle.color(0xFF5D6C80)
    private let line = SessionStyle.color(0xFFE3E9F2)

    private var allowed: Bool { model.session.peer.permissions.contains(Caps.FILES) }
    private var activeItems: [SessionTransferItem] { transfers.items.filter { $0.preparing || $0.state == .running || $0.state == .paused || $0.state == .failed } }
    private var receivedItems: [SessionTransferItem] { transfers.items.filter { !$0.preparing && $0.state == .complete && $0.direction == .download } }
    private var sentItems: [SessionTransferItem] { transfers.items.filter { !$0.preparing && $0.state == .complete && $0.direction == .upload } }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            if transfers.importing {
                HStack(spacing: 10) {
                    ProgressView().tint(SessionStyle.blue)
                    Text("正在读取本机文件…").font(.system(size: 13)).foregroundColor(muted)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(surface)
            }
            if !allowed {
                deniedView
            } else if browsing {
                browserView
            } else {
                homeView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .foregroundColor(ink)
        .colorScheme(.light)
        .task { await resolveDefaultDirectory() }
        .onChange(of: transfers.message) { value in
            if let value { model.toast(value); transfers.message = nil }
        }
        .sheet(isPresented: $documents) {
            DocumentTransferPicker { urls in
                documents = false
                let target = uploadTarget
                Task { await transfers.upload(urls, to: target) }
            }
        }
        .sheet(isPresented: $photos) {
            PhotoTransferPicker { urls, cleanup in
                photos = false
                let target = uploadTarget
                Task {
                    await transfers.upload(urls, to: target)
                    if let cleanup { try? FileManager.default.removeItem(at: cleanup) }
                }
            } failed: {
                photos = false
                model.toast("无法读取所选照片或视频")
            }
        }
        .alert("新建文件夹", isPresented: $creatingFolder) {
            TextField("文件夹名称", text: $newFolderName)
            Button("取消", role: .cancel) { newFolderName = "" }
            Button("创建") { submitCreateFolder() }
        } message: {
            Text("在当前远端目录中创建新文件夹")
        }
    }

    private var headerBar: some View {
        HStack(spacing: 0) {
            Button {
                if !goBack() { model.setPanel(.none) }
            } label: {
                Image(systemName: browsing ? "chevron.left" : "xmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(ink)
                    .frame(width: 52, height: 52)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(browsing ? "返回上一级" : "关闭文件传输")

            Text(model.remote.title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(ink)
                .lineLimit(1)
                .frame(maxWidth: .infinity)

            Color.clear.frame(width: 52, height: 52)
        }
        .background(surface)
        .overlay(Rectangle().fill(line).frame(height: 0.5), alignment: .bottom)
    }

    private var deniedView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "lock.doc").font(.system(size: 36)).foregroundColor(muted)
            Text("对端未授予文件传输权限").font(.system(size: 16, weight: .semibold)).foregroundColor(ink)
            Button("返回") { model.setPanel(.none) }
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 10)
                .background(SessionStyle.blue)
                .cornerRadius(10)
                .buttonStyle(.plain)
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var homeView: some View {
        ScrollView {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 10) {
                    homeActionCard(title: "发送照片 & 视频", icon: "photo.on.rectangle.angled", tint: SessionStyle.color(0xFF5B7CFA)) {
                        uploadTarget = FileTransferEngine.defaultDirectory
                        photos = true
                    }
                    homeActionCard(title: "发送文件", icon: "folder.fill", tint: SessionStyle.color(0xFFF59E0B)) {
                        uploadTarget = FileTransferEngine.defaultDirectory
                        documents = true
                    }
                    homeActionCard(title: "从电脑下载文件到手机", icon: "arrow.down.doc.fill", tint: SessionStyle.blue) {
                        history = []
                        browsing = true
                        browse(FileTransferEngine.rootPath, push: false)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 18)
                .background(surface)

                VStack(alignment: .leading, spacing: 16) {
                    if activeItems.isEmpty && receivedItems.isEmpty && sentItems.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "arrow.up.arrow.down.circle").font(.system(size: 30)).foregroundColor(muted.opacity(0.5))
                            Text("暂无传输任务").font(.system(size: 13)).foregroundColor(muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 36)
                    } else {
                        if !activeItems.isEmpty {
                            transferSection(title: "传输中", items: activeItems, showCancelAll: true)
                        }
                        if !receivedItems.isEmpty {
                            transferSection(title: "已接收", items: receivedItems, showCancelAll: false)
                        }
                        if !sentItems.isEmpty {
                            transferSection(title: "已发送", items: sentItems, showCancelAll: false)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 20)

                VStack(spacing: 4) {
                    Text("发送到电脑：\(defaultRemotePath ?? "电脑端默认下载目录")")
                        .font(.system(size: 12))
                        .foregroundColor(muted)
                        .multilineTextAlignment(.center)
                    Text("接收文件将保存至本机“文件” App → Farwing → Farwing")
                        .font(.system(size: 12))
                        .foregroundColor(muted)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
        }
    }

    private func homeActionCard(title: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(tint.opacity(0.14)).frame(width: 52, height: 52)
                    Image(systemName: icon).font(.system(size: 24)).foregroundColor(tint)
                }
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(transfers.importing)
    }

    private func transferSection(title: String, items: [SessionTransferItem], showCancelAll: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(title)（\(items.count)）").font(.system(size: 14, weight: .semibold)).foregroundColor(ink)
                Spacer()
                if showCancelAll {
                    Button("全部取消") { model.run { await transfers.cancelAll() } }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SessionStyle.color(0xFFE5484D))
                        .buttonStyle(.plain)
                }
            }
            ForEach(items) { item in
                LightTransferTile(
                    item: item,
                    ink: ink,
                    muted: muted,
                    line: line,
                    retry: { transfers.retry(item.id) },
                    pause: { transfers.pause(item.id) },
                    cancel: { model.run { await transfers.cancel(item.id) } }
                )
            }
        }
    }

    private var browserView: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack {
                    Text(listing.path.isEmpty ? "快捷路径 / 根目录" : listing.path)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(ink)
                        .textSelection(.enabled)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    if loading { ProgressView().scaleEffect(0.8).tint(SessionStyle.blue) }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white)
                .cornerRadius(9)
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(line, lineWidth: 1))

                HStack(spacing: 4) {
                    toolbarButton("上一级", disabled: loading) { _ = goBack() }
                    toolbarButton("快捷路径", disabled: loading) { history = []; browse(FileTransferEngine.rootPath, push: false) }
                    toolbarButton("新建文件夹", disabled: loading || listing.path.isEmpty) { newFolderName = ""; creatingFolder = true }
                    toolbarButton("上传到此目录", disabled: loading || transfers.importing) { uploadTarget = uploadDirectory; documents = true }
                    toolbarButton("刷新", disabled: loading) { browse(listing.path, push: false) }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(surface)
            .overlay(Rectangle().fill(line).frame(height: 0.5), alignment: .bottom)

            ScrollView {
                LazyVStack(spacing: 0) {
                    if listing.entries.isEmpty && !loading {
                        VStack(spacing: 8) {
                            Image(systemName: "folder").font(.system(size: 28)).foregroundColor(muted.opacity(0.5))
                            Text("目录为空").font(.system(size: 13)).foregroundColor(muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 48)
                    }
                    ForEach(Array(listing.entries.enumerated()), id: \.offset) { index, entry in
                        HStack(spacing: 12) {
                            Image(systemName: isDirectory(entry) ? "folder.fill" : "doc.fill")
                                .font(.system(size: 22))
                                .foregroundColor(isDirectory(entry) ? SessionStyle.blue : muted)
                                .frame(width: 28)
                            Button {
                                if isDirectory(entry) { browse(path(entry), push: true) } else { download(entry) }
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.name).font(.system(size: 14, weight: .medium)).foregroundColor(ink).lineLimit(1)
                                    if !isDirectory(entry) {
                                        Text(ByteCountFormatter.string(fromByteCount: Int64(clamping: entry.size), countStyle: .file))
                                            .font(.system(size: 11))
                                            .foregroundColor(muted)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button { download(entry) } label: {
                                Image(systemName: "arrow.down.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(SessionStyle.blue)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("下载 " + entry.name)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        if index + 1 < listing.entries.count {
                            Divider().padding(.leading, 56)
                        }
                    }
                }
            }
            .background(Color.white)
        }
    }

    private func toolbarButton(_ title: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(disabled ? muted.opacity(0.45) : SessionStyle.blue)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(Color.white)
                .cornerRadius(7)
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var uploadDirectory: String { listing.path.isEmpty ? FileTransferEngine.defaultDirectory : listing.path }
    private func isDirectory(_ entry: Fpp.FileEntry) -> Bool { (2...4).contains(entry.kind) }
    private func path(_ entry: Fpp.FileEntry) -> String { remoteEntryPath(entry, directory: listing.path) }
    private func download(_ entry: Fpp.FileEntry) {
        var entry = entry
        entry.path = path(entry)
        transfers.download(entry)
        model.toast("已加入下载队列：" + entry.name)
    }

    @discardableResult
    private func goBack() -> Bool {
        guard browsing else { return false }
        if let previous = history.popLast() {
            browse(previous, push: false)
            return true
        }
        browsing = false
        return true
    }

    private func resolveDefaultDirectory() async {
        guard allowed else { return }
        if let result = try? await transfers.engine.list(path: FileTransferEngine.defaultDirectory), !result.path.isEmpty {
            defaultRemotePath = result.path
        }
    }

    private func submitCreateFolder() {
        let trimmed = newFolderName.trimmingCharacters(in: .whitespacesAndNewlines)
        newFolderName = ""
        guard !trimmed.isEmpty, !listing.path.isEmpty else { return }
        let parent = listing.path
        model.run {
            _ = try await transfers.engine.mkdir(parent: parent, name: trimmed)
            model.toast("已新建文件夹：" + trimmed)
            browse(parent, push: false)
        }
    }

    private func browse(_ target: String, push: Bool) {
        loading = true
        requestRevision += 1
        let revision = requestRevision
        let previous = listing.path
        model.run {
            defer { if requestRevision == revision { loading = false } }
            let next = try await transfers.engine.list(path: target)
            guard requestRevision == revision else { return }
            if push { history.append(previous) }
            listing = next
        }
    }
}

@MainActor private struct LightTransferTile: View {
    let item: SessionTransferItem
    let ink: Color
    let muted: Color
    let line: Color
    let retry: () -> Void
    let pause: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: item.direction == .upload ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                    .foregroundColor(item.direction == .upload ? SessionStyle.color(0xFFF59E0B) : SessionStyle.blue)
                Text(item.name).font(.system(size: 13, weight: .medium)).foregroundColor(ink).lineLimit(1)
                Spacer(minLength: 4)
                Text(label).font(.system(size: 11, weight: .medium)).foregroundColor(item.state == .failed ? SessionStyle.color(0xFFE5484D) : muted)
            }
            if let progress = item.progress, item.state != .complete {
                ProgressView(value: min(Double(progress.transferred) / Double(max(progress.total, 1)), 1)).tint(SessionStyle.blue)
                Text(ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.transferred), countStyle: .file) + " / " + ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.total), countStyle: .file))
                    .font(.system(size: 11))
                    .foregroundColor(muted)
            } else if let progress = item.progress, progress.total > 0 {
                Text(ByteCountFormatter.string(fromByteCount: Int64(clamping: progress.total), countStyle: .file))
                    .font(.system(size: 11))
                    .foregroundColor(muted)
            }
            if item.state != .complete && item.state != .cancelled {
                HStack(spacing: 14) {
                    if !item.preparing {
                        if item.state == .running { Button("暂停", action: pause).foregroundColor(SessionStyle.blue) }
                        else if item.state == .paused || item.state == .failed { Button(item.state == .paused ? "继续" : "重试", action: retry).foregroundColor(SessionStyle.blue) }
                    }
                    Spacer()
                    Button("取消", action: cancel).foregroundColor(SessionStyle.color(0xFFE5484D))
                }
                .font(.system(size: 12, weight: .medium))
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(SessionStyle.color(0xFFF8FAFC))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(line, lineWidth: 1))
    }

    private var label: String {
        if item.preparing { return "准备中" }
        switch item.state {
        case .running: return "传输中"
        case .paused: return "已暂停"
        case .complete: return item.direction == .upload ? "已发送" : "已接收"
        case .failed: return item.progress?.error ?? item.publishingError ?? "失败，可重试"
        case .cancelled: return "已取消"
        }
    }
}

@MainActor private struct DocumentTransferPicker: UIViewControllerRepresentable {
    let selected: ([URL]) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(selected) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item, .folder], asCopy: false)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }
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
    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .any(of: [.images, .videos])
        configuration.selectionLimit = 20
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }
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
                        if let error { throw error }
                        guard let url else { throw OperationError.unavailable }
                        let proposed = provider.suggestedName ?? "媒体"
                        let base = (try? FileResume.safeName(proposed)) ?? "媒体"
                        let suffix = url.pathExtension.isEmpty ? "" : "." + url.pathExtension
                        let name = "\(index + 1)-" + (base.hasSuffix(suffix) ? base : base + suffix)
                        let target = directory.appendingPathComponent(name)
                        try FileManager.default.copyItem(at: url, to: target)
                        continuation.resume(returning: target)
                    } catch { continuation.resume(throwing: error) }
                }
            }
        }
    }
}
