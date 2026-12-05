import SwiftUI
import FarwingProtocol

@MainActor struct ProfileView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var alias = false
    var body: some View {
        Page {
            Text("我的").font(.system(size: 24, weight: .semibold))
            SoftCard(padding: 20) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 14) {
                        Image(systemName: "person.fill").font(.title).foregroundColor(FarwingTheme.primary).frame(width: 52, height: 52).background(FarwingTheme.primary.opacity(0.1)).clipShape(Circle())
                        VStack(alignment: .leading, spacing: 5) { Text(userName).font(.title3.bold()); Text(repository.preferences.server?.address ?? "仅使用局域网直连").font(.caption).foregroundColor(FarwingTheme.secondary).lineLimit(2) }
                        Spacer(); if repository.preferences.server != nil { StatusBadge(online: repository.presenceStatus == .online) }
                    }
                    if let config = repository.preferences.server { Text(presenceTitle + " · " + (config.mode == .pin ? "SHA-256 指纹已固定" : config.mode == .system ? "系统 CA" : "自定义 CA")).font(.caption).foregroundColor(FarwingTheme.secondary); if config.mode == .pin { Text(config.trustMaterial).font(.system(size: 10, design: .monospaced)).foregroundColor(FarwingTheme.secondary).textSelection(.enabled) } }
                    if repository.account { Button("本机 · " + (repository.data.devices?.currentDevice.displayName ?? repository.preferences.alias)) { alias = true }.disabled(repository.data.devices == nil) }
                    else { NavigationLink("服务器与账号") { ServerSetupView() } }
                }
            }
            SoftCard {
                NavigationLink { DownloadsView() } label: { InfoRow(title: "已接收文件", symbol: "folder") }; Divider()
                NavigationLink { NoticesView() } label: { HStack(spacing: 0) { InfoRow(title: "消息通知", symbol: "bell", chevron: repository.data.notices.unread == 0); if repository.data.notices.unread > 0 { Text(repository.data.notices.unread > 99 ? "99+" : String(repository.data.notices.unread)).font(.caption).foregroundColor(.white).padding(5).background(FarwingTheme.error).clipShape(Capsule()).padding(.trailing, 16) } } }.disabled(!repository.account); Divider()
                NavigationLink { RecordsView() } label: { InfoRow(title: "连接记录", symbol: "clock.arrow.circlepath", enabled: repository.account) }.disabled(!repository.account); Divider()
                NavigationLink { FriendsView() } label: { InfoRow(title: "好友与设备授权", symbol: "person.2", enabled: repository.account) }.disabled(!repository.account)
            }.buttonStyle(.plain)
            SoftCard {
                NavigationLink { AuthSessionsView() } label: { InfoRow(title: "登录设备管理", symbol: "laptopcomputer.and.iphone", enabled: repository.account) }.disabled(!repository.account); Divider()
                NavigationLink { SettingsView() } label: { InfoRow(title: "设置", symbol: "gearshape") }
            }.buttonStyle(.plain)
        }.toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $alias) { EntrySheet(title: "本机设备别名", value: repository.preferences.alias) { value in app.perform { try await repository.rename(repository.key.deviceId, value) } } }
    }
    private var userName: String { if let user = repository.preferences.credentials.account { return user.nickname.isEmpty ? user.username : user.nickname }; return repository.preferences.lanOnly ? "局域网模式" : "游客" }
    private var presenceTitle: String { switch repository.presenceStatus { case .online: return "服务器在线"; case .offline: return "服务器离线"; case .connecting: return "正在连接服务器"; case .reconnecting: return "正在重新连接" } }
}
@MainActor struct FriendsView: View {
    @State private var refreshing = false
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var adding = false
    @State private var removing: String?
    var body: some View {
        Page {
            if !repository.data.requests.incoming.isEmpty {
                Text("收到的申请").font(.headline)
                SoftCard { ForEach(repository.data.requests.incoming, id: \.id) { request in HStack { InfoRow(title: request.user.label, subtitle: request.user.username, chevron: false); Button("拒绝") { app.perform { try await repository.resolveFriendRequest(request.id, accept: false) } }; Button("同意") { app.perform { try await repository.resolveFriendRequest(request.id, accept: true) } }.padding(.trailing, 16) } } }
            }
            if !repository.data.requests.outgoing.isEmpty { Text("发出的申请").font(.headline); SoftCard { ForEach(repository.data.requests.outgoing, id: \.id) { request in HStack { InfoRow(title: request.user.label, subtitle: "等待接受", chevron: false); Button("撤销") { app.perform { try await repository.cancelFriendRequest(request.id) } }.padding(.trailing, 16) } } } }
            Text("我的好友").font(.headline)
            if repository.data.friends.isEmpty { EmptyPanel(title: "暂无好友", detail: "添加好友后，可以按设备设置共享权限。", symbol: "person.2") }
            SoftCard { ForEach(repository.data.friends, id: \.user.userId) { friend in HStack(spacing: 0) { NavigationLink { GrantsView(friendId: friend.user.userId) } label: { InfoRow(title: friend.user.label, subtitle: friend.user.username) }.buttonStyle(.plain); Button { removing = friend.user.userId } label: { Image(systemName: "person.badge.minus").foregroundColor(FarwingTheme.error) }.padding(.trailing, 16).accessibilityLabel("删除好友") } } }
        }.subpage("好友与设备授权").task { await refresh() }.refreshable { await refresh() }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button { adding = true } label: { Image(systemName: "person.badge.plus") }.accessibilityLabel("添加好友") } }
        .sheet(isPresented: $adding) { EntrySheet(title: "对方账号", value: "") { value in app.perform { try await repository.friendRequest(value.trimmingCharacters(in: .whitespacesAndNewlines)) } } }
        .alert("删除好友？", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) { Button("取消", role: .cancel) {}; Button("删除", role: .destructive) { if let id = removing { app.perform { try await repository.removeFriend(id) } }; removing = nil } } message: { Text("删除后，对方将失去你授予的设备访问权限。") }
    }
    private func refresh() async { guard !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshFriends() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
}
let capabilityLabels: [(String, String)] = [(Caps.VIEW,"观看屏幕"),(Caps.CONTROL,"远程控制"),(Caps.CLIPBOARD,"剪贴板"),(Caps.FILES,"文件传输"),(Caps.PORTS,"端口转发"),(Caps.POWER,"电源管理"),(Caps.AUDIO,"收听桌面音频"),(Caps.MICROPHONE,"麦克风"),(Caps.DISPLAY,"显示器配置"),(Caps.DIAGNOSTICS,"诊断"),(Caps.ANNOTATION,"批注"),(Caps.CAMERA,"摄像头"),(Caps.LISTEN,"收听主控音频")]
@MainActor struct GrantsView: View {
    let friendId: String
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @Environment(\.dismiss) private var dismiss
    @State private var grants: API.Grants?
    @State private var deviceId = ""
    var body: some View {
        Page {
            SoftCard(padding: 16) { Picker("设备", selection: $deviceId) { Text("所有设备的默认授权").tag(""); ForEach(devices, id: \.deviceId) { Text($0.displayName).tag($0.deviceId) } } }
            if grants != nil {
                if !deviceId.isEmpty {
                    if grants?.devices[deviceId] != nil { Button("恢复继承默认授权") { grants?.devices[deviceId] = nil } }
                    else { Text("此设备继承默认授权，修改后将保存为设备专用授权。").font(.caption).foregroundColor(FarwingTheme.secondary) }
                }
                SoftCard(padding: 16) { ForEach(capabilityLabels, id: \.0) { capability, title in Toggle(title, isOn: Binding(get: { selected.contains(capability) }, set: { enabled in var value = selected; if enabled { if !value.contains(capability) { value.append(capability) } } else { value.removeAll { $0 == capability } }; if deviceId.isEmpty { grants?.default = value } else { grants?.devices[deviceId] = value } })).padding(.vertical, 7) } }
                PrimaryAction(title: "保存授权", enabled: app.busy == 0) { if let grants { app.perform { try await repository.saveGrants(friendId, grants); dismiss() } } }
            } else { Button("加载授权") { load() } }
        }.subpage("设备授权").onAppear { load() }
    }
    private var selected: [String] { grants?.devices[deviceId] ?? grants?.default ?? [] }
    private var devices: [API.Device] { guard let list = repository.data.devices else { return [] }; var seen = Set<String>(); return ([list.currentDevice] + list.own).filter { seen.insert($0.deviceId).inserted } }
    private func load() { app.perform { grants = try await repository.grants(friendId); try await repository.refreshDevices() } }
}
@MainActor struct RecordsView: View {
    @State private var refreshing = false
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    var body: some View {
        Page {
            if repository.data.records.isEmpty { EmptyPanel(title: "暂无连接记录", detail: "成功或失败的服务器会话会显示在这里。", symbol: "clock.arrow.circlepath") }
            ForEach(repository.data.records, id: \.id) { record in SoftCard { InfoRow(title: "\(record.controller.label) → \(record.host.label)", symbol: "clock", subtitle: "\(dateLabel(record.startedAt)) · \(outcome(record.outcome))" + (record.direct ? " · 直连" : ""), chevron: false) } }
        }.subpage("连接记录").task { await refresh() }.refreshable { await refresh() }
    }
    private func refresh() async { guard !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshRecords() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
    private func outcome(_ value: API.RecordOutcome) -> String { switch value { case .open: return "进行中"; case .ended: return "已结束"; case .rejected: return "已拒绝"; case .codeInvalid: return "访问码错误"; case .noAnswer: return "无人应答"; case .busy: return "对方忙" } }
}
@MainActor struct NoticesView: View {
    @State private var refreshing = false
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    var body: some View {
        Page {
            if repository.data.notices.notices.isEmpty { EmptyPanel(title: "暂无消息", detail: "好友申请及设备消息会显示在这里。", symbol: "bell") }
            ForEach(repository.data.notices.notices, id: \.id) { notice in SoftCard { Button { if !notice.read { app.perform { try await repository.markRead(notice.id) } } } label: { HStack { InfoRow(title: noticeLabels[notice.kind] ?? notice.kind, symbol: "bell", subtitle: dateLabel(notice.createdAt), chevron: false); if !notice.read { Text("未读").font(.caption).foregroundColor(FarwingTheme.error).padding(.trailing, 16) } } }.buttonStyle(.plain) } }
        }.subpage("消息通知").task { await refresh() }.refreshable { await refresh() }
        .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("全部已读") { app.perform { try await repository.markRead() } }.disabled(repository.data.notices.unread == 0) } }
    }
    private func refresh() async { guard !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshNotices() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
}
private let noticeLabels = ["friend.request":"收到好友申请","friend.accepted":"好友申请已接受","friend.grants":"好友设备授权变更","friend.removed":"好友关系变更","device.online":"设备上线","device.offline":"设备离线","device.added":"新增登录设备","device.removed":"设备已移除","access.changed":"设备访问方式变更","connection.incoming":"远控连接请求","connection.refused":"连接请求未通过","connection.own":"账号设备连接","power.remote":"好友发起了远程电源操作","admin.certificate":"服务器证书获取失败","admin.node_offline":"中转节点离线","admin.registered":"新账号已注册"]
@MainActor struct AuthSessionsView: View {
    @State private var refreshing = false
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var selected: String?
    var body: some View {
        Page {
            if repository.data.authSessions.isEmpty { EmptyPanel(title: "暂无登录记录", detail: "登录此账号的设备会显示在这里。") }
            ForEach(repository.data.authSessions, id: \.deviceId) { session in SoftCard { HStack { InfoRow(title: session.deviceAlias.isEmpty ? session.deviceId : session.deviceAlias, symbol: "laptopcomputer.and.iphone", subtitle: "\(session.platform.rawValue) · \(dateLabel(session.lastUsedAt))", chevron: false); if session.current { Text("本机").font(.caption.bold()).padding(.trailing, 16) } else { Button("下线") { selected = session.deviceId }.padding(.trailing, 16) } } } }
        }.subpage("登录设备管理").task { await refresh() }.refreshable { await refresh() }
        .alert("下线设备？", isPresented: Binding(get: { selected != nil }, set: { if !$0 { selected = nil } })) { Button("取消", role: .cancel) {}; Button("下线", role: .destructive) { if let id = selected { app.perform { try await repository.revokeLogin(id) } }; selected = nil } } message: { Text("这台设备需要重新登录后才能访问账号。") }
    }
    private func refresh() async { guard !refreshing else { return }; refreshing = true; defer { refreshing = false }; do { try await repository.refreshLogins() } catch is CancellationError {} catch { app.message(userMessage(error)) } }
}
