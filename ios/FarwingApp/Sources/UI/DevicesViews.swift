import SwiftUI
import ImageIO
import FarwingProtocol

enum DeviceFilter: String, CaseIterable { case all = "全部设备", online = "在线", offline = "离线", shared = "好友共享" }
@MainActor struct DevicesView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var refreshing = false
    @State private var filter = DeviceFilter.all
    @State private var collapsed = Set<String>()
    var body: some View {
        Page {
            HStack { Text("可控设备").font(.system(size: 24, weight: .semibold)); Spacer(); Menu { Picker("筛选设备", selection: $filter) { ForEach(DeviceFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) } } } label: { Label(filter.rawValue, systemImage: "slider.horizontal.3").font(.caption).padding(10).background(FarwingTheme.card).clipShape(Capsule()) }; Button { Task { await refresh() } } label: { if refreshing { ProgressView() } else { Image(systemName: "arrow.clockwise") } }.disabled(!repository.account || refreshing) }
            if !repository.account {
                EmptyPanel(title: "登录后查看设备", detail: "账号设备和好友共享设备会在这里显示。")
                NavigationLink("配置服务器或登录") { ServerSetupView() }.frame(maxWidth: .infinity)
            } else {
                if groups.isEmpty { EmptyPanel(title: "暂无可控设备", detail: "在电脑上打开 Farwing 并登录同一个账号，或请朋友授予设备权限。") }
                ForEach(groups, id: \.0) { group, devices in
                    Button { if !collapsed.insert(group).inserted { collapsed.remove(group) } } label: { HStack { Text("\(group) \(devices.count)"); Image(systemName: collapsed.contains(group) ? "chevron.down" : "chevron.up") }.font(.caption).foregroundColor(FarwingTheme.secondary) }
                    if !collapsed.contains(group) { ForEach(devices, id: \.deviceId) { device in NavigationLink { DeviceDetailView(id: device.deviceId) } label: { DeviceCard(device: device) }.buttonStyle(.plain) } }
                }
            }
        }.toolbar(.hidden, for: .navigationBar)
        .refreshable { await refresh() }
        .task { await refresh() }
    }
    private func refresh() async { guard repository.account, !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshDevices() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
    private var groups: [(String, [API.Device])] {
        guard let list = repository.data.devices else { return [] }
        return [("在线设备", list.own.filter(\.online)), ("好友共享", list.shared), ("离线设备", list.own.filter { !$0.online })].compactMap { title, all in
            if filter == .shared && title != "好友共享" { return nil }
            let devices = all.filter { $0.deviceId != list.currentDevice.deviceId && (filter != .online || $0.online) && (filter != .offline || !$0.online) }.sorted { $0.online != $1.online ? $0.online : $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
            return devices.isEmpty ? nil : (title, devices)
        }
    }
}
@MainActor struct WallpaperView: View {
    let device: API.Device
    @EnvironmentObject private var repository: FarwingRepository
    @State private var image: UIImage?
    var body: some View {
        GeometryReader { box in
            ZStack {
                LinearGradient(colors: [FarwingTheme.primary.opacity(0.15), FarwingTheme.field, FarwingTheme.primary.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
                if let image { Image(uiImage: image).resizable().scaledToFill().frame(width: box.size.width, height: box.size.height).clipped() }
                else { Image(systemName: device.platform == .ios || device.platform == .android ? "iphone" : "desktopcomputer").font(.system(size: 30)).foregroundColor(FarwingTheme.primary) }
            }
        }.task(id: device.wallpaperUrl) {
            await repository.loadWallpaper(device)
            if let data = repository.wallpapers[device.deviceId] { image = Self.thumbnail(data) }
        }.accessibilityLabel("\(device.displayName) 的壁纸")
    }
    private static func thumbnail(_ data: Data) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 960, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary) else { return nil }; return UIImage(cgImage: image)
    }
}
@MainActor struct DeviceCard: View {
    let device: API.Device
    var body: some View {
        SoftCard { HStack(spacing: 12) {
            WallpaperView(device: device).frame(width: 132, height: 80)
            VStack(alignment: .leading, spacing: 7) { Text(device.displayName).font(.system(size: 16, weight: .medium)).lineLimit(1); HStack { Image(systemName: "desktopcomputer").foregroundColor(FarwingTheme.secondary); StatusBadge(online: device.online); if !device.participants.isEmpty { Text("\(device.participants.count) 人").font(.caption).foregroundColor(FarwingTheme.secondary) } } }
            Spacer(minLength: 0); Image(systemName: "chevron.right").font(.caption).foregroundColor(FarwingTheme.secondary).padding(.trailing, 12)
        } }
    }
}
@MainActor struct DeviceDetailView: View {
    let id: String
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var sessions: SessionCoordinator
    @Environment(\.dismiss) private var dismiss
    @State private var detail: API.DeviceDetail?
    @State private var rename = false
    @State private var deleting = false
    @State private var choosing = false
    @State private var showingDetails = false
    @State private var power: DeviceTool?
    private var device: API.Device? { ((repository.data.devices?.own ?? []) + (repository.data.devices?.shared ?? [])).first { $0.deviceId == id } }
    var body: some View {
        Page {
            if let device {
                SoftCard {
                    ZStack(alignment: .bottom) {
                        WallpaperView(device: device).aspectRatio(16 / 9, contentMode: .fit).frame(maxHeight: 340).clipped()
                        Button("立即连接") { app.perform { try await sessions.device(id, title: device.displayName) } }.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).padding(.bottom, 16).disabled(!device.online || app.busy > 0)
                    }
                    HStack(spacing: 0) {
                        ForEach([DeviceTool.files, .view, .audio, .wake]) { tool in Button { perform(tool) } label: { toolColumn(tool.title, symbol: tool.symbol) }.disabled(!available(device, tool)) }
                        NavigationLink { MoreToolsView(id: id) } label: { toolColumn("更多", symbol: "ellipsis.circle") }
                    }.padding(.vertical, 18)
                }
                HStack { Text("快捷入口").font(.headline); Spacer(); Button("管理") { choosing = true }.font(.caption) }
                let quick = repository.preferences.quickTools.compactMap(DeviceTool.init(rawValue:))
                if quick.isEmpty { AddEntryCard(title: "添加快捷入口") { choosing = true } }
                else { SoftCard { ForEach(quick) { tool in Button { perform(tool) } label: { InfoRow(title: tool.title, symbol: tool.symbol, enabled: available(device, tool)) }.disabled(!available(device, tool)); if tool != quick.last { Divider() } } }.buttonStyle(.plain) }
                SoftCard { Button { showingDetails = true; app.perform { detail = try await repository.detail(id) } } label: { InfoRow(title: "设备信息", symbol: "info.circle", subtitle: device.platform.rawValue + " · " + device.version) } }.buttonStyle(.plain)
            } else { EmptyPanel(title: "设备不可用", detail: "设备可能已被删除或授权已失效。") }
        }.subpage(device?.displayName ?? "设备详情")
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { if repository.data.devices?.own.contains(where: { $0.deviceId == id }) == true { Menu { Button("修改名称") { rename = true }; Button("删除设备", role: .destructive) { deleting = true } } label: { Image(systemName: "ellipsis") } } } }
        .sheet(isPresented: $rename) { EntrySheet(title: "设备名称", value: device?.alias ?? "") { value in app.perform { try await repository.rename(id, value) } } }
        .sheet(isPresented: $choosing) { quickToolsEditor }
        .sheet(isPresented: $showingDetails) { NavigationStack { Page { if let detail { SoftCard(padding: 20) { VStack(alignment: .leading, spacing: 14) { Text("设备 ID：\(detail.deviceId)").textSelection(.enabled); Text("系统：\(detail.os)"); Text("版本：\(detail.version)"); if let id = detail.connectId { Text("协助设备号：\(formatAssistId(id))") }; if let hardware = detail.hardware { Text("CPU：\(hardware.cpu)"); Text("显卡：\(hardware.video.joined(separator: "、"))"); Text("屏幕：\(hardware.screen)") } } } } else { ProgressView() } }.subpage("设备信息").toolbar { ToolbarItem(placement: .confirmationAction) { Button("关闭") { showingDetails = false } } } } }
        .alert("删除设备？", isPresented: $deleting) { Button("取消", role: .cancel) {}; Button("删除", role: .destructive) { app.perform { try await repository.deleteDevice(id); dismiss() } } } message: { Text("删除后，该设备需要重新登录。") }
        .confirmationDialog("确认电源操作？", isPresented: Binding(get: { power != nil }, set: { if !$0 { power = nil } }), titleVisibility: .visible) { if let tool = power { Button(tool.title, role: .destructive) { app.perform { try await repository.power(id, tool == .reboot ? .reboot : .shutdown) }; power = nil } } } message: { Text("当前工作可能中断。") }
    }
    private func toolColumn(_ title: String, symbol: String) -> some View { VStack(spacing: 9) { Image(systemName: symbol).font(.system(size: 23)); Text(title).font(.system(size: 11)) }.frame(maxWidth: .infinity) }
    private var quickToolsEditor: some View {
        NavigationStack {
            Page {
                SoftCard(padding: 16) {
                    ForEach(DeviceTool.allCases) { tool in
                        Toggle(tool.title, isOn: Binding(get: { repository.preferences.quickTools.contains(tool.rawValue) }, set: { enabled in
                            app.perform { try repository.updatePreferences { pref in
                                if enabled { if !pref.quickTools.contains(tool.rawValue) { pref.quickTools.append(tool.rawValue) } }
                                else { pref.quickTools.removeAll { $0 == tool.rawValue } }
                            } }
                        })).padding(.vertical, 8)
                    }
                }
            }.subpage("快捷入口").toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { choosing = false } } }
        }
    }
    private func perform(_ tool: DeviceTool) {
        guard let device else { return }
        if tool == .reboot || tool == .shutdown { power = tool; return }
        app.perform { if tool == .wake { try await repository.power(id, .wake); app.message("已发送唤醒请求") } else { try await sessions.device(id, title: device.displayName, purpose: tool == .files ? .files : (tool == .audio ? .audio : .desktop), watchOnly: tool == .view) } }
    }
}
func available(_ device: API.Device, _ tool: DeviceTool) -> Bool {
    let permitted = device.owner == nil || device.granted.contains(tool.capability)
    guard permitted else { return false }
    return tool == .wake ? device.wolSupported && !device.online : device.online
}
@MainActor struct MoreToolsView: View {
    let id: String
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var sessions: SessionCoordinator
    @State private var editing = false
    @State private var power: DeviceTool?
    private var device: API.Device? { ((repository.data.devices?.own ?? []) + (repository.data.devices?.shared ?? [])).first { $0.deviceId == id } }
    var body: some View {
        Page { SoftCard {
            ForEach(Array(orderedTools(repository.preferences.toolOrder).enumerated()), id: \.element) { index, tool in
                HStack(spacing: 0) {
                    Button { perform(tool) } label: { InfoRow(title: tool.title, symbol: tool.symbol, enabled: device.map { available($0, tool) } ?? false, chevron: !editing) }.buttonStyle(.plain).disabled(editing || !(device.map { available($0, tool) } ?? false))
                    if editing { Button { move(tool, -1) } label: { Image(systemName: "arrow.up") }.disabled(index == 0); Button { move(tool, 1) } label: { Image(systemName: "arrow.down") }.disabled(index == DeviceTool.allCases.count - 1).padding(.horizontal, 18) }
                }; if index < DeviceTool.allCases.count - 1 { Divider() }
            }
        } }.subpage("更多工具").toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button(editing ? "完成" : "调整顺序") { editing.toggle() } } }
        .confirmationDialog("确认电源操作？", isPresented: Binding(get: { power != nil }, set: { if !$0 { power = nil } }), titleVisibility: .visible) { if let tool = power { Button(tool.title, role: .destructive) { app.perform { try await repository.power(id, tool == .reboot ? .reboot : .shutdown) }; power = nil } } } message: { Text("当前工作可能中断。") }
    }
    private func move(_ tool: DeviceTool, _ step: Int) { app.perform { try repository.updatePreferences { pref in var tools = orderedTools(pref.toolOrder); if let index = tools.firstIndex(of: tool), tools.indices.contains(index + step) { tools.swapAt(index, index + step); pref.toolOrder = tools.map(\.rawValue) } } } }
    private func perform(_ tool: DeviceTool) { guard let device else { return }; if tool == .reboot || tool == .shutdown { power = tool; return }; app.perform { if tool == .wake { try await repository.power(id, .wake); app.message("已发送唤醒请求") } else { try await sessions.device(id, title: device.displayName, purpose: tool == .files ? .files : (tool == .audio ? .audio : .desktop), watchOnly: tool == .view) } } }
}
