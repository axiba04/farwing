import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor struct ControlDrawerView: View {
    @ObservedObject var model: SessionViewModel
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.white.opacity(0.3)).frame(width: 36, height: 4).padding(9).contentShape(Rectangle()).gesture(DragGesture().onEnded { if $0.translation.height > 35 { model.setPanel(.none) } })
            HStack {
                if model.drawerPage != .home { Button { model.drawerPage = .home } label: { Image(systemName: "chevron.left") } }
                Spacer(); Text(model.drawerPage.rawValue).font(.headline); Spacer()
                Button { model.setPanel(.none) } label: { Image(systemName: "xmark") }.accessibilityLabel("关闭控制面板")
            }.padding(.horizontal, 18).padding(.bottom, 16)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch model.drawerPage {
                    case .home: home
                    case .display: display
                    case .security: security
                    case .input: input
                    case .more: more
                    case .network: network
                    case .advanced: advanced
                    }
                }.padding(14)
            }
        }.background(SessionStyle.panel).cornerRadius(18).foregroundColor(.white).tint(.blue).colorScheme(.dark)
    }
    private var home: some View {
        Group {
            ScrollView(.horizontal, showsIndicators: true) { HStack(spacing: 18) {
                quick("切换屏幕", "display.2", enabled: (model.session.peer.displays?.displays.count ?? 0) > 1) { model.switchScreen() }
                quick("锁屏", "lock") { model.system(.lock) }
                quick("安全桌面", "keyboard") { model.system(.sas) }
                quick("桌面静音", model.session.peer.desktopAudioMuted ? "speaker.slash.fill" : "speaker.wave.2", enabled: allowed(Caps.AUDIO)) { model.session.setDesktopAudioMuted(!model.session.peer.desktopAudioMuted) }
                quick("麦克风", model.session.peer.microphoneOn ? "mic.fill" : "mic.slash", enabled: allowed(Caps.MICROPHONE)) { model.run { try await model.session.setMicrophone(!model.session.peer.microphoneOn) } }
                quick("批注", "pencil.tip", enabled: allowed(Caps.ANNOTATION)) { model.setPanel(.annotations) }
                quick("文件", "folder", enabled: allowed(Caps.FILES)) { model.setPanel(.files) }
                quick("剪贴板", "doc.on.clipboard", enabled: allowed(Caps.CLIPBOARD)) { model.clipboard(true) }
            }.padding(.vertical, 8) }
            SessionCard { ForEach(DrawerPage.allCases.filter { $0 != .home }, id: \.self) { page in SessionAction(title: page.rawValue) { model.drawerPage = page } } }
            SessionCard {
                SessionAction(title: model.session.peer.relayOnly ? "恢复自动路由" : "切换中转", enabled: model.session.peer.canForceRelay) { model.run { try await model.session.setRelayOnly(!model.session.peer.relayOnly) } }
                SessionAction(title: "重新连接") { model.run { try await model.session.reconnect() } }
                SessionAction(title: "断开连接", icon: "power") { model.ask(.disconnect) }.foregroundColor(.red)
            }
        }
    }
    private var display: some View {
        Group {
            SessionCard {
                Picker("帧率", selection: Binding(get: { model.displayPreference.fps }, set: model.fps)) { ForEach([UInt32(30),60,90,120,144], id: \.self) { Text("\($0) 帧").tag($0) } }
                Picker("画质", selection: Binding(get: { model.displayPreference.quality }, set: { model.quality($0) })) {
                    Text("自动").tag(SessionJSON.Quality.auto); Text("流畅 · 2 Mbps").tag(SessionJSON.Quality.low); Text("标准 · 6 Mbps").tag(SessionJSON.Quality.standard)
                    Text("高清 · 12 Mbps").tag(SessionJSON.Quality.high); Text("超清 · 24 Mbps").tag(SessionJSON.Quality.ultra); Text("自定义").tag(SessionJSON.Quality.custom)
                }
                if model.displayPreference.quality == .custom {
                    SessionSlider(title: "自定义码率", value: Double(model.displayPreference.customBitrateKbps)/1_000, range: 0.5...50, step: 0.5, format: { formatBitrateMbps(Int($0*1_000)) }) { model.quality(.custom, kbps: UInt32(snapBitrateKbps(Int($0*1_000)))) }
                }
                Picker("编码", selection: Binding(get: { model.preferences.codec?.rawValue ?? "auto" }, set: { model.codec(SessionJSON.Codec(rawValue: $0)) })) { Text("自动").tag("auto"); Text("H.264").tag("h264"); Text("AV1").tag("av1") }
            }.disabled(!allowed(Caps.VIEW) || !model.session.peer.controlHeld)
            SessionCard {
                Toggle("画面填充", isOn: Binding(get: { model.displayPreference.fillScreen }, set: model.fill))
                Toggle("双指捏合缩放", isOn: preference(\.pinchToZoom))
                Toggle("自适应防遮挡", isOn: preference(\.avoidCutout))
                SessionAction(title: "复位画面缩放", icon: "arrow.counterclockwise") { model.resetZoom() }
            }
            SessionCard {
                Text("显示器").font(.caption).foregroundColor(.gray)
                ForEach(model.session.peer.displays?.displays ?? [], id: \.id) { screen in
                    SessionAction(title: screenTitle(screen) + (screen.id == model.screen?.id ? " · 当前" : ""), icon: "display", enabled: allowed(Caps.VIEW)) { model.capture(screen.id) }
                }
                if let screen = model.screen {
                    Menu("分辨率 · \(screen.width)×\(screen.height)") { ForEach(Array(screen.modes.enumerated()), id: \.offset) { _, mode in Button("\(mode.width)×\(mode.height)") { model.resolution(mode) } } }.disabled(!model.canDisplay)
                    Menu("显示缩放 · \(screen.scale)%") { ForEach(screen.scales.isEmpty ? [UInt32(100),125,150,175,200] : screen.scales, id: \.self) { percent in Button("\(percent)%") { model.scale(percent) } } }.disabled(!model.canDisplay)
                }
            }
            SessionCard {
                Text("超级屏 / 虚拟屏").font(.caption).foregroundColor(.gray)
                ForEach(virtualDisplayPresets(deviceWidth: Int(UIScreen.main.nativeBounds.width), deviceHeight: Int(UIScreen.main.nativeBounds.height)), id: \.label) { preset in
                    Menu(preset.label) {
                        Button("使用超级屏") { model.ask(.exclusive(preset.width, preset.height)) }
                        Button("新增虚拟显示器") { model.run { try await model.session.display.addVirtual(width: preset.width, height: preset.height, exclusive: false) } }
                    }.disabled(!model.canVirtual)
                }
                if model.session.peer.displays?.displays.contains(where: { $0.kind == Fpp.DisplayKind.exclusive.rawValue }) == true { SessionAction(title: "退出超级屏", enabled: model.canVirtual) { model.run { try await model.session.display.exitExclusive() } } }
                ForEach((model.session.peer.displays?.displays ?? []).filter { $0.kind == Fpp.DisplayKind.virtual.rawValue }, id: \.id) { screen in SessionAction(title: "删除 " + screenTitle(screen), enabled: model.canVirtual) { model.ask(.removeDisplay(screen.id)) } }
            }
        }
    }
    private var security: some View {
        Group {
            SessionCard {
                Toggle("退出时锁定远端电脑", isOn: preference(\.lockOnExit))
                Toggle("仅观看模式", isOn: Binding(get: { model.watchOnly }, set: model.watch))
                Toggle("自动同步剪贴板", isOn: Binding(get: { model.clipboardSync }, set: model.clipboardAuto)).disabled(!allowed(Caps.CLIPBOARD))
            }
            SessionCard {
                Text("参与者").font(.caption).foregroundColor(.gray)
                ForEach(model.session.peer.participants?.participants ?? [], id: \.id) { person in VStack(alignment: .leading, spacing: 4) {
                    Text((person.nickname.isEmpty ? person.deviceName : person.nickname) + (person.you ? "（你）" : ""))
                    if person.id == model.session.peer.participants?.controlling { Text("当前持有控制权").font(.caption).foregroundColor(.blue) }
                } }
                Text(model.session.peer.permissions.sorted().joined(separator: " · ")).font(.caption).foregroundColor(.gray)
            }
            SessionCard {
                SessionAction(title: "获取控制权", enabled: allowed(Caps.CONTROL) && !model.session.peer.controlHeld) { model.watch(false) }
                SessionAction(title: "请求本次控制", enabled: allowed(Caps.CONTROL) && !model.session.peer.controlHeld) { model.run { try await model.session.requestControl(true, ask: true); model.watchOnly = false; model.updateGate() } }
                SessionAction(title: "释放控制权", enabled: model.session.peer.controlHeld) { model.watch(true) }
            }
        }
    }
    private var input: some View {
        Group {
            SessionCard {
                Picker("输入方式", selection: preference(\.inputMode)) { Text("屏幕触控").tag(InputMode.directTouch.rawValue); Text("鼠标指针").tag(InputMode.pointerMouse.rawValue) }
                if model.preferences.mode() == .directTouch { Toggle("平板原生触控", isOn: preference(\.tabletTouch)); Toggle("虚拟鼠标盘", isOn: preference(\.virtualMouse)) }
                else { Toggle("鼠标按键条", isOn: preference(\.mouseButtons)) }
                SessionSlider(title: "鼠标灵敏度", value: Double(model.preferences.mouseSensitivity), range: 20...200, step: 5, format: { "\(Int($0))%" }) { value in model.updatePreferences { $0.mouseSensitivity = Int(value) } }
                Toggle("显示远端光标", isOn: Binding(get: { model.wantsCursor }, set: model.cursor)).disabled(!allowed(Caps.VIEW))
                Text("光标由主机绘制，客户端不会叠加第二个光标。").font(.caption).foregroundColor(.gray)
            }
            SessionCard { Toggle("右 Ctrl → Win", isOn: preference(\.rightCtrlAsGui)); Toggle("Alt + Caps → Alt + Tab", isOn: preference(\.altCapsAsAltTab)); Toggle("右 Alt → Esc", isOn: preference(\.rightAltAsEscape)); Toggle("麦克风快捷入口", isOn: preference(\.microphoneShortcut)) }
        }
    }
    private var more: some View {
        Group {
            SessionCard {
                SessionAction(title: "批注", icon: "pencil.tip", enabled: allowed(Caps.ANNOTATION)) { model.setPanel(.annotations) }
                SessionAction(title: "文件传输", icon: "folder", enabled: allowed(Caps.FILES)) { model.setPanel(.files) }
                SessionAction(title: "发送本机剪贴板", enabled: allowed(Caps.CLIPBOARD)) { model.clipboard(false) }
                SessionAction(title: "拉取远端剪贴板", enabled: allowed(Caps.CLIPBOARD)) { model.clipboard(true) }
            }
            SessionCard {
                SessionAction(title: "Ctrl + Alt + Del", enabled: allowed(Caps.CONTROL)) { model.system(.sas) }
                SessionAction(title: "任务管理器", enabled: allowed(Caps.CONTROL)) { model.system(.taskManager) }
                SessionAction(title: "重启电脑", enabled: model.canPower) { model.ask(.reboot) }
                SessionAction(title: "关闭电脑", enabled: model.canPower) { model.ask(.shutdown) }.foregroundColor(.red)
                if !model.canPower { Text("电源操作需要服务器账号及远端电源权限。").font(.caption).foregroundColor(.gray) }
            }
        }
    }
    private var network: some View {
        Group {
            SessionCard { HStack { Image(systemName: "wifi").font(.title2); VStack(alignment: .leading) { Text(model.network.latencyLabel).font(.headline); Text(routeLabel(model.session.qos, forwarded: model.session.peer.forwardedMedia)).font(.caption) } }.foregroundColor(SessionStyle.severity(model.network.signalSeverity)) }
            SessionCard { Toggle("常驻显示网络状态", isOn: preference(\.showNetworkHud)) }
            SessionCard { ForEach(model.network.rows(), id: \.title) { row in HStack(alignment: .top) { Text(row.title).foregroundColor(.gray); Spacer(); Text(row.title == "低延迟解码" ? "VideoToolbox / WebRTC 默认策略" : row.value).multilineTextAlignment(.trailing) }.font(.system(size: 12, design: .monospaced)) } }
        }
    }
    private var advanced: some View {
        Group {
            SessionCard {
                Toggle("强制使用中转", isOn: Binding(get: { model.session.peer.relayOnly }, set: { enabled in model.run { try await model.session.setRelayOnly(enabled) } })).disabled(!model.session.peer.canForceRelay)
                Picker("工具栏", selection: preference(\.toolbarVisibility)) { Text("5 秒自动收起").tag(ToolbarVisibility.globalHide); Text("始终展开").tag(ToolbarVisibility.neverHide) }
            }
            SessionCard {
                Text("操控指南").font(.headline)
                Text("屏幕触控：点按、双击和拖动直接操作桌面；鼠标回退时长按右键、双指滚动。开启平板原生触控后，多点触控直接交给 Windows。\n\n鼠标指针：单指滑动移动指针，点按左键，双指点按右键、同向滑动滚动；快速双击后保持第二指按住可拖动。鼠标盘的“锁拖”允许单手持续拖拽，再点“释放”结束。\n\n双指张合缩放；缩放后双指同向移动平移画面，点击倍率胶囊复位。三指轻点打开键盘，三指横划切换显示器。\n\n拖动工具栏手柄可停靠四边，拖动鼠标按键栏中央握柄调整位置。PC 键盘按屏幕宽度自适应，顶部修饰键可粘滞组合，点“清除”释放。\n\n外接键盘保留 USB HID 键码；iPad 鼠标 / 触控板支持悬停、点击和滚轮。系统保留的快捷键可能由 iOS 优先处理。").font(.system(size: 13)).foregroundColor(.white.opacity(0.75))
            }
        }
    }
    private func preference<T>(_ path: WritableKeyPath<RemotePreferences, T>) -> Binding<T> { Binding(get: { model.preferences[keyPath: path] }, set: { value in model.updatePreferences { $0[keyPath: path] = value } }) }
    private func allowed(_ capability: String) -> Bool { model.session.peer.permissions.contains(capability) }
    private func quick(_ title: String, _ icon: String, enabled: Bool = true, action: @escaping () -> Void) -> some View { Button(action: action) { VStack(spacing: 7) { Image(systemName: icon).font(.title3); Text(title).font(.system(size: 10)) }.frame(width: 56) }.buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.4) }
}

@MainActor struct SessionSlider: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String
    let commit: (Double) -> Void
    @State private var draft: Double?
    var body: some View { VStack(alignment: .leading) { HStack { Text(title); Spacer(); Text(format(draft ?? value)).font(.caption).foregroundColor(.gray) }; Slider(value: Binding(get: { min(max(draft ?? value, range.lowerBound), range.upperBound) }, set: { draft = $0 }), in: range, step: step, onEditingChanged: { editing in if !editing { if let draft { commit(draft) }; draft = nil } }) } }
}
