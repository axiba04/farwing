import SwiftUI
import FarwingProtocol
import FarwingNetwork

@MainActor struct AssistView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var sessions: SessionCoordinator
    @State private var refreshing = false
    @State private var target = ""
    @State private var code = ""
    @State private var favorites = false
    @State private var remark: API.SavedDevice?
    var body: some View {
        Page(maxWidth: 680, glow: true) {
            Text("远程协助").font(.system(size: 24, weight: .semibold))
            SoftCard(padding: 28) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("伙伴设备").font(.system(size: 20, weight: .semibold))
                    SoftTextField(title: "000 000 000", text: Binding(get: { formatAssistId(target) }, set: { target = assistDigits($0) }), keyboard: .numberPad)
                    SoftTextField(title: "访问码（可选）", text: $code, secure: true).onChange(of: code) { code = String($0.prefix(256)) }
                    PrimaryAction(title: "开始远控", enabled: assistDigits(target).count == 9 && !repository.preferences.lanOnly && repository.preferences.credentials.token() != nil && app.busy == 0) { connect(target) }
                    Text("输入伙伴的 9 位设备号。无访问码时，需要对方确认连接。").font(.caption).foregroundColor(FarwingTheme.secondary)
                    if repository.account { Divider(); HStack(spacing: 22) { Spacer(); Button("最近连接") { favorites = false }.foregroundColor(!favorites ? FarwingTheme.primary : FarwingTheme.secondary); Divider().frame(height: 14); Button("收藏设备") { favorites = true }.foregroundColor(favorites ? FarwingTheme.primary : FarwingTheme.secondary); Spacer() }.font(.system(size: 14)).buttonStyle(.plain).padding(.top, 4) }
                }
            }.frame(maxWidth: 440).frame(maxWidth: .infinity)
            if repository.preferences.lanOnly { NavigationLink("连接服务器后使用远程协助") { ServerSetupView() }.frame(maxWidth: .infinity) }
            if repository.account {
                let items = favorites ? repository.data.favorites : repository.data.recent
                if items.isEmpty { EmptyPanel(title: favorites ? "暂无收藏设备" : "暂无最近连接", detail: "连接过的伙伴设备会显示在这里。", symbol: "person.2") }
                ForEach(items, id: \.publisherDeviceId) { item in
                    SoftCard {
                        HStack {
                            Button { connect(item.connectId) } label: { InfoRow(title: label(item), symbol: "desktopcomputer", subtitle: formatAssistId(item.connectId), chevron: false) }.buttonStyle(.plain)
                            Button { app.perform { try await repository.favorite(item, enabled: !isFavorite(item)) } } label: { Image(systemName: isFavorite(item) ? "star.fill" : "star").foregroundColor(isFavorite(item) ? .orange : FarwingTheme.secondary) }.accessibilityLabel(isFavorite(item) ? "取消收藏" : "收藏")
                            Button { remark = item } label: { Image(systemName: "square.and.pencil") }.accessibilityLabel("修改备注").padding(.horizontal, 16)
                        }
                    }
                }
            }
        }.toolbar(.hidden, for: .navigationBar)
        .task { await refresh() }
        .refreshable { await refresh() }
        .sheet(isPresented: Binding(get: { remark != nil }, set: { if !$0 { remark = nil } })) { if let item = remark { EntrySheet(title: "设备备注", value: repository.preferences.recentRemarks[item.publisherDeviceId] ?? item.remark) { value in app.perform { try await repository.saveRemark(item, value) } } } }
    }
    private func refresh() async { guard repository.account, !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshSaved() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
    private func label(_ item: API.SavedDevice) -> String { let remark = repository.preferences.recentRemarks[item.publisherDeviceId] ?? item.remark; return remark.isEmpty ? formatAssistId(item.connectId) : remark }
    private func isFavorite(_ item: API.SavedDevice) -> Bool { item.isFavorite || repository.data.favorites.contains { $0.publisherDeviceId == item.publisherDeviceId } }
    private func connect(_ id: String) { app.perform { try await sessions.assist(id, code: code.isEmpty ? nil : code) } }
}
@MainActor struct LanView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var sessions: SessionCoordinator
    @State private var address = ""
    @State private var port = "28890"
    @State private var code = ""
    @State private var method = 0
    @State private var refreshing = false
    @State private var selected: KnownLanHost?
    var body: some View {
        Page(maxWidth: 680) {
            HStack { Text("局域网").font(.system(size: 24, weight: .semibold)); Spacer(); Button(refreshing ? "扫描中…" : "扫描设备") { Task { await scan() } }.disabled(refreshing) }
            Text("扫描同一局域网中的 Farwing 主机，或使用地址直连。").font(.subheadline).foregroundColor(FarwingTheme.secondary)
            if repository.lanDevices.isEmpty { EmptyPanel(title: "等待发现设备", detail: "请保持电脑端 Farwing 在线，并允许局域网访问。", symbol: "network") }
            ForEach(repository.lanDevices, id: \.announce.deviceId) { device in
                SoftCard { Button { choose(KnownLanHost(deviceId: device.announce.deviceId, publicKey: device.announce.publicKey, name: device.announce.name, address: device.address, port: device.port, seenAt: 0)) } label: { InfoRow(title: device.announce.name.isEmpty ? device.announce.deviceId : device.announce.name, symbol: "desktopcomputer", subtitle: "\(device.address):\(device.port) · 身份已验证") } }.buttonStyle(.plain)
            }
            if !repository.preferences.knownHosts.isEmpty {
                Text("已知主机").font(.headline)
                SoftCard { ForEach(repository.preferences.knownHosts, id: \.deviceId) { host in Button { choose(host) } label: { InfoRow(title: host.name, symbol: "clock", subtitle: "\(host.address):\(host.port)") }; if host.deviceId != repository.preferences.knownHosts.last?.deviceId { Divider() } } }.buttonStyle(.plain)
            }
            SoftCard(padding: 20) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("地址直连").font(.headline)
                    SoftTextField(title: "主机地址 / IPv6", text: Binding(get: { address }, set: { address = $0; selected = nil }), keyboard: .URL)
                    SoftTextField(title: "端口", text: Binding(get: { port }, set: { port = String($0.filter(\.isNumber).prefix(5)); selected = nil }), keyboard: .numberPad)
                    Picker("验证方式", selection: $method) { Text("设备密钥").tag(0); Text("访问码").tag(1); Text("主机确认").tag(2) }.pickerStyle(.segmented)
                    if method == 1 { SoftTextField(title: "访问码", text: $code, secure: true) }
                    PrimaryAction(title: "连接主机", enabled: !address.isEmpty && (method != 1 || !code.isEmpty) && app.busy == 0) {
                        app.perform { let authorization: DirectConnectClient.Authorization = method == 1 ? .accessCode(code) : (method == 2 ? .hostConfirmation : .deviceKey()); try await sessions.direct(address: address, port: port, method: authorization, known: selected) }
                    }
                }
            }
        }.toolbar(.hidden, for: .navigationBar).refreshable { await scan() }
    }
    private func scan() async { guard !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.scanLan() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
    private func choose(_ host: KnownLanHost) { selected = host; address = host.address; port = String(host.port) }
}
