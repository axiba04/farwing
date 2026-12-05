import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor struct SettingsView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @State private var signOut = false
    @State private var about = false
    var body: some View {
        Page {
            SoftCard(padding: 16) { Toggle("远程开机支持 Wake On LAN", isOn: Binding(get: { repository.preferences.wol }, set: { enabled in app.perform { try repository.changeWol(enabled) } })).disabled(!repository.account || app.busy > 0) }
            Text("将本机用作局域网唤醒代理。请保持 Farwing 在前台在线，确保目标电脑接通电源，并在网卡及固件中启用 Wake On LAN。iOS 后台挂起期间无法持续接收唤醒请求。").font(.caption).foregroundColor(FarwingTheme.secondary).padding(.horizontal, 16)
            SoftCard {
                NavigationLink { RemotePreferencesView() } label: { InfoRow(title: "默认远控偏好", symbol: "slider.horizontal.3") }; Divider()
                NavigationLink { ServerSetupView() } label: { InfoRow(title: "服务器与证书管理", symbol: "checkmark.shield", subtitle: repository.preferences.server?.address) }; Divider()
                Button { about = true } label: { InfoRow(title: "关于 Farwing", symbol: "info.circle") }
            }.buttonStyle(.plain)
            if !repository.account && !repository.preferences.lanOnly { Text("远程开机代理需要登录账号。").font(.caption).foregroundColor(FarwingTheme.secondary) }
        }.subpage("设置")
        .safeAreaInset(edge: .bottom) {
            if repository.preferences.credentials.token() != nil {
                SoftCard { Button { signOut = true } label: { Text("退出登录").font(.system(size: 16, weight: .semibold)).foregroundColor(FarwingTheme.error).frame(maxWidth: .infinity).frame(minHeight: 56) } }.padding(16).frame(maxWidth: 760).frame(maxWidth: .infinity).background(FarwingTheme.background)
            }
        }
        .alert("退出登录？", isPresented: $signOut) { Button("取消", role: .cancel) {}; Button("退出", role: .destructive) { app.perform { await app.sessions.stop(); try await repository.signOut() } } } message: { Text("退出后，本机将停止在线会话及远程开机代理。") }
        .alert("关于 Farwing", isPresented: $about) { Button("关闭", role: .cancel) {} } message: { Text("Farwing 0.1.0\n支持自建服务器和局域网直连的远程桌面客户端。") }
    }
}
@MainActor struct RemotePreferencesView: View {
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    private var current: RemotePreferences { repository.preferences.remote }
    var body: some View {
        Page {
            SoftCard(padding: 16) {
                VStack(spacing: 16) {
                    Picker("画质", selection: setting(\.quality)) { ForEach(SessionJSON.Quality.allCases, id: \.self) { Text(qualityName($0)).tag($0) } }
                    if current.quality == .custom {
                        VStack(alignment: .leading) {
                            Text(formatBitrateMbps(Int(current.customBitrateKbps))).font(.caption).foregroundColor(FarwingTheme.secondary)
                            Slider(value: Binding(get: { Double(current.customBitrateKbps) / 1_000 }, set: { value in change { $0.customBitrateKbps = UInt32(snapBitrateKbps(Int(value * 1_000))) } }), in: 0.5...50, step: 0.5).accessibilityLabel("自定义码率 Mbps")
                            Text(trafficLabel(mobileTrafficMbPerMinute(Int(current.customBitrateKbps)))).font(.caption).foregroundColor(FarwingTheme.secondary)
                        }
                    }
                    Divider()
                    Picker("编码", selection: Binding(get: { current.codec?.rawValue ?? "auto" }, set: { value in change { $0.codec = SessionJSON.Codec(rawValue: value) } })) { Text("自动").tag("auto"); Text("H.264").tag("h264"); Text("AV1").tag("av1") }
                    Picker("帧率", selection: setting(\.fps)) { ForEach([UInt32(30), 60, 90, 120, 144], id: \.self) { Text("\($0) 帧").tag($0) } }
                    Divider()
                    Toggle("画面填充", isOn: setting(\.fillScreen)); Toggle("双指捏合缩放", isOn: setting(\.pinchToZoom))
                    Toggle("自适应防遮挡", isOn: setting(\.avoidCutout)); Toggle("常驻显示网络状态", isOn: setting(\.showNetworkHud))
                    Divider()
                    Picker("触控与鼠标", selection: Binding(get: { current.mode().rawValue }, set: { value in change { $0.inputMode = value } })) { Text("屏幕触控").tag(InputMode.directTouch.rawValue); Text("鼠标指针").tag(InputMode.pointerMouse.rawValue) }
                    if current.mode() == .directTouch { Toggle("平板触控模式", isOn: setting(\.tabletTouch)); Toggle("虚拟鼠标", isOn: setting(\.virtualMouse)) }
                    else { Toggle("显示鼠标按键", isOn: setting(\.mouseButtons)); Toggle("捕获外接鼠标", isOn: setting(\.immersiveMouse)) }
                    VStack(alignment: .leading) { Text("鼠标灵敏度 \(min(max(current.mouseSensitivity, 20), 200))%").font(.caption); Slider(value: Binding(get: { Double(min(max(current.mouseSensitivity, 20), 200)) }, set: { value in change { $0.mouseSensitivity = Int(value) } }), in: 20...200, step: 5) }
                }
            }
            SoftCard(padding: 16) {
                VStack(spacing: 16) {
                    Toggle("退出远控时锁定远端电脑", isOn: setting(\.lockOnExit)); Toggle("麦克风快捷入口", isOn: setting(\.microphoneShortcut))
                    Toggle("右 Ctrl = Win", isOn: setting(\.rightCtrlAsGui)); Toggle("Alt + Caps = Alt + Tab", isOn: setting(\.altCapsAsAltTab)); Toggle("右 Alt = Esc", isOn: setting(\.rightAltAsEscape))
                    Picker("自动隐藏工具栏", selection: setting(\.toolbarVisibility)) { Text(ToolbarVisibility.globalHide.detail).tag(ToolbarVisibility.globalHide); Text(ToolbarVisibility.neverHide.detail).tag(ToolbarVisibility.neverHide) }
                }
            }
            Text("显示偏好会作为新会话的默认值；每台设备保存的帧率、画质、显示器与分辨率设置优先恢复。iOS 使用 WebRTC 的 VideoToolbox 解码器。").font(.caption).foregroundColor(FarwingTheme.secondary)
        }.subpage("默认远控偏好")
    }
    private func setting<T>(_ path: WritableKeyPath<RemotePreferences, T>) -> Binding<T> { Binding(get: { current[keyPath: path] }, set: { value in change { $0[keyPath: path] = value } }) }
    private func change(_ change: @escaping (inout RemotePreferences) -> Void) { app.perform { try repository.updatePreferences { change(&$0.remote) } } }
    private func qualityName(_ quality: SessionJSON.Quality) -> String { switch quality { case .auto: return "自动"; case .low: return "流畅 · 2 Mbps"; case .standard: return "标准 · 6 Mbps"; case .high: return "高清 · 12 Mbps"; case .ultra: return "超清 · 24 Mbps"; case .custom: return "自定义 · \(formatBitrateMbps(Int(current.customBitrateKbps)))" } }
}
