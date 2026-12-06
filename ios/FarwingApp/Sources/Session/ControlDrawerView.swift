import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor struct ControlDrawerView: View {
    @ObservedObject var model: SessionViewModel
    @State private var customMode: Bool?
    private var settings: Fpp.StreamSettings? { model.session.peer.stream?.settings }
    private var activeFps: UInt32 { settings.flatMap { $0.fps > 0 ? $0.fps : nil } ?? model.displayPreference.fps }
    private var qualityCode: Int32 { settings?.quality ?? qualityWire(model.displayPreference.quality) }
    private var bitrate: UInt32 { settings.flatMap { $0.quality == Fpp.Quality.custom.rawValue && $0.bitrateKbps > 0 ? $0.bitrateKbps : nil } ?? model.displayPreference.customBitrateKbps }
    private var custom: Bool { customMode ?? (qualityCode == Fpp.Quality.custom.rawValue) }
    private var viewAllowed: Bool { model.canConfigureVideo }
    private var controlling: Bool { model.session.controlReady && model.session.peer.controlHeld }
    private var removable: [Fpp.Display] { (model.session.peer.displays?.displays ?? []).filter { $0.kind == Fpp.DisplayKind.virtual.rawValue } }
    private var qualityLabel: String { qualityCode == Fpp.Quality.custom.rawValue ? formatBitrateMbps(Int(bitrate)) : DisplayQualityPreset.fromCode(qualityCode)?.title ?? "自动" }
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.white.opacity(0.35)).frame(width: 34, height: 4).padding(12).frame(maxWidth: .infinity).contentShape(Rectangle()).gesture(DragGesture().onEnded { if $0.translation.height > 35 { model.dismissControls() } }).accessibilityLabel("下滑关闭控制中心")
            if model.drawerPage != .home {
                HStack { Button(action: model.back) { Image(systemName: "chevron.left") }.accessibilityLabel("返回上一页"); Spacer(); Text(model.drawerPage.rawValue).font(.headline); Spacer(); Button { model.dismissControls() } label: { Image(systemName: "xmark") }.accessibilityLabel("关闭控制面板") }.padding(.horizontal, 18).padding(.bottom, 12)
            }
            ScrollViewReader { proxy in
                ScrollView { VStack(alignment: .leading, spacing: 14) { Color.clear.frame(height: 0).id("top"); page }.padding(14) }
                    .onChange(of: model.drawerPage) { _ in proxy.scrollTo("top", anchor: .top) }
            }
        }.background(SessionStyle.panel).cornerRadius(18).foregroundColor(.white).tint(SessionStyle.blue).colorScheme(.dark)
    }
    @ViewBuilder private var page: some View {
        switch model.drawerPage {
        case .home: home
        case .display: display
        case .resolution: resolution
        case .scale: scale
        case .superScreen: virtualSize(exclusive: true)
        case .virtualDisplay: virtualSize(exclusive: false)
        case .removeVirtual: removeVirtual
        case .security: security
        case .participants: participants
        case .peripherals: peripherals
        case .keyboard: keyboard
        case .mouse: mouse
        case .more: more
        case .network: network
        case .toolbar: toolbar
        case .advanced: advanced
        case .guide: guide
        case .system: system
        }
    }
    private var home: some View {
        Group {
            ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 8) {
                quick("退出远控", "rectangle.portrait.and.arrow.right") { model.ask(.disconnect) }
                quick("旋转屏幕", "rotate.right") { model.rotate() }
                if model.pipSupported && model.remote.purpose == .desktop {
                    quick("小窗模式", model.pipActive ? "pip.exit" : "pip.enter", selected: model.pipActive, enabled: model.track != nil) { model.togglePiP() }
                }
                quick("声音", model.session.peer.desktopAudioMuted ? "speaker.slash" : "speaker.wave.2", selected: !model.session.peer.desktopAudioMuted, enabled: allowed(Caps.AUDIO)) { model.session.setDesktopAudioMuted(!model.session.peer.desktopAudioMuted) }
                quick("仅观看", "eye", selected: !model.session.peer.controlHeld, enabled: allowed(Caps.CONTROL)) { model.watch(model.session.peer.controlHeld) }
                quick("全屏窗口", "arrow.up.left.and.arrow.down.right", selected: model.displayPreference.fillScreen) { model.fill(!model.displayPreference.fillScreen) }
                if model.preferences.microphoneShortcut { quick("麦克风", "mic", selected: model.session.peer.microphoneOn, enabled: allowed(Caps.MICROPHONE)) { microphone(!model.session.peer.microphoneOn) } }
            } }
            Text("操作").font(.caption).foregroundColor(.gray)
            inputSettings
            SessionCard {
                nav("显示", .display, subtitle: displaySummaryLabel(fps: Int(activeFps), maxRefreshHz: Float(UIScreen.main.maximumFramesPerSecond), qualityLabel: qualityLabel), icon: "display")
                Divider(); nav("安全", .security, icon: "lock.shield")
                Divider(); nav("外设", .peripherals, subtitle: "键盘 \(model.peripherals.keyboards.count) · 鼠标 \(model.peripherals.mice.count)", icon: "keyboard")
                Divider(); nav("更多", .more, subtitle: metric(model.session.qos.rttMs, unit: " ms"), icon: "ellipsis.circle")
            }
            SessionCard { nav("系统快捷操作", .system, icon: "command") }
        }
    }
    private var inputSettings: some View {
        SessionCard {
            SessionSegments(labels: ["屏幕触控", "鼠标指针"], selected: model.preferences.mode() == .pointerMouse ? 1 : 0) { index in model.updatePreferences { $0.inputMode = (index == 0 ? InputMode.directTouch : .pointerMouse).rawValue } }
            if model.preferences.mode() == .directTouch {
                SessionToggle(title: "平板触控模式", value: preference(\.tabletTouch), subtitle: tabletTouchSubtitle(enabled: model.preferences.tabletTouch, hostSupportsTouch: model.session.peer.features.contains(FppFeature.TOUCH), controlReady: model.session.controlReady))
                Divider(); SessionToggle(title: "虚拟鼠标", value: preference(\.virtualMouse))
            } else { SessionToggle(title: "显示鼠标按键", value: preference(\.mouseButtons)) }
        }
    }
    private var display: some View {
        Group {
            Text("帧率与画面").font(.caption).foregroundColor(.gray)
            SessionCard {
                let rates: [UInt32] = [30, 60, 90, 120, 144]
                SessionSegments(labels: rates.map { "\($0) 帧" }, selected: rates.firstIndex(of: activeFps) ?? -1, enabled: viewAllowed) { model.fps(rates[$0]) }
                if let notice = frameRateCapNotice(fps: Int(activeFps), maxRefreshHz: Float(UIScreen.main.maximumFramesPerSecond)) { hint(notice + "，本地渲染受屏幕刷新率上限约束") }
            }
            SessionCard {
                SessionSegments(labels: ["预设画质", "自定义码率"], selected: custom ? 1 : 0, enabled: viewAllowed) { index in customMode = index == 1; if index == 1 && qualityCode != Fpp.Quality.custom.rawValue { model.quality(.custom, kbps: bitrate) } }
                if custom {
                    SessionSlider(title: "自定义码率", value: Double(bitrate)/1_000, range: 0.5...50, step: 0.5, format: { formatBitrateMbps(Int($0*1_000)) }, endpoints: ("极致省流", "超清画质"), preview: { trafficLabel(mobileTrafficMbPerMinute(Int($0*1_000))) }) { model.quality(.custom, kbps: UInt32(snapBitrateKbps(Int($0*1_000)))) }.disabled(!viewAllowed)
                } else {
                    let presets = DisplayQualityPreset.allCases
                    SessionSegments(labels: presets.map(\.label), selected: presets.firstIndex { $0.quality.rawValue == qualityCode } ?? -1, enabled: viewAllowed) { model.quality(qualityJson(presets[$0].quality)) }
                    hint(trafficLabel((DisplayQualityPreset.fromCode(qualityCode) ?? .auto).trafficMbPerMinute(measuredKbps: model.session.qos.incomingKbps)))
                }
            }
            Text("多显示屏管理").font(.caption).foregroundColor(.gray)
            SessionCard {
                let screens = model.session.peer.displays?.displays ?? []
                if screens.isEmpty { hint("正在等待主机提供显示屏") }
                ForEach(screens, id: \.id) { screen in SessionNavigationRow(title: screenTitle(screen), subtitle: "\(screen.width)×\(screen.height)", enabled: viewAllowed, selected: screen.id == model.screen?.id, arrow: false) { model.capture(screen.id) } }
                Divider()
                nav("分辨率", .resolution, subtitle: model.screen.map { "\($0.width)×\($0.height)" }, enabled: model.canDisplay && !(model.screen?.modes.isEmpty ?? true))
                nav("缩放", .scale, subtitle: model.screen.map { "\(max($0.scale, 100))%" }, enabled: model.canDisplay && model.screen != nil)
                if model.canVirtual {
                    if screens.contains(where: { $0.kind == Fpp.DisplayKind.exclusive.rawValue }) { SessionNavigationRow(title: "退出超级屏") { model.run { try await model.session.display.exitExclusive() } } }
                    else { nav("切换使用超级屏", .superScreen) }
                    nav("新建虚拟屏", .virtualDisplay)
                    nav("删除虚拟屏", .removeVirtual, enabled: !removable.isEmpty)
                }
            }
            SessionCard {
                SessionToggle(title: "自适应防遮挡", value: preference(\.avoidCutout)); Divider()
                SessionToggle(title: "画面填充", value: Binding(get: { model.displayPreference.fillScreen }, set: model.fill)); Divider()
                SessionToggle(title: "双指捏合缩放", value: preference(\.pinchToZoom)); Divider()
                SessionNavigationRow(title: "缩放复位", arrow: false, action: model.resetZoom)
            }
        }
    }
    private var resolution: some View {
        SessionCard { if let screen = model.screen {
            ForEach(Array(screen.modes.enumerated()), id: \.offset) { _, size in
                SessionNavigationRow(title: "\(size.width)×\(size.height)" + (size == screen.preferred ? " · 推荐" : ""), enabled: model.canDisplay, selected: size.width == screen.width && size.height == screen.height, arrow: false) { model.resolution(size) }
            }
        } else { hint("正在等待主机提供显示屏") } }
    }
    private var scale: some View {
        SessionCard { if let screen = model.screen { ForEach(screen.scales.isEmpty ? [UInt32(100),125,150,175,200] : screen.scales, id: \.self) { percent in
            SessionNavigationRow(title: "\(percent)%" + (percent == screen.recommendedScale ? " · 推荐" : ""), enabled: model.canDisplay, selected: screen.scale == percent, arrow: false) { model.scale(percent) }
        } } else { hint("正在等待主机提供显示屏") } }
    }
    private func virtualSize(exclusive: Bool) -> some View {
        SessionCard {
            Text("选择分辨率").font(.headline)
            ForEach(virtualDisplayPresets(deviceWidth: Int(UIScreen.main.bounds.width * UIScreen.main.scale), deviceHeight: Int(UIScreen.main.bounds.height * UIScreen.main.scale)), id: \.label) { preset in
                SessionNavigationRow(title: preset.label, enabled: model.canVirtual, arrow: false) {
                    if exclusive { model.ask(.exclusive(preset.width, preset.height)) }
                    else { model.run { try await model.session.display.addVirtual(width: preset.width, height: preset.height, exclusive: false); model.back() } }
                }
            }
        }
    }
    private var removeVirtual: some View { SessionCard { if removable.isEmpty { hint("没有可删除的虚拟屏") }; ForEach(removable, id: \.id) { screen in SessionNavigationRow(title: screenTitle(screen), enabled: model.canVirtual, arrow: false) { model.ask(.removeDisplay(screen.id)) } } } }
    private var security: some View {
        Group {
            SessionCard { SessionToggle(title: "退出远控时自动锁定远端电脑", value: preference(\.lockOnExit)) }
            SessionCard {
                SessionToggle(title: "同步剪贴板", value: Binding(get: { model.clipboardSync }, set: model.clipboardAuto), enabled: allowed(Caps.CLIPBOARD))
                SessionNavigationRow(title: "拉取远端剪贴板", enabled: allowed(Caps.CLIPBOARD), arrow: false) { model.clipboard(true) }
                SessionNavigationRow(title: "发送本机剪贴板", enabled: allowed(Caps.CLIPBOARD), arrow: false) { model.clipboard(false) }
            }
            SessionCard { nav("参与者与权限", .participants) }
        }
    }
    private var participants: some View {
        Group {
            SessionCard {
                Text("参与者").font(.headline)
                let people = model.session.peer.participants?.participants ?? []
                if people.isEmpty { hint("暂无参与者信息") }
                ForEach(people, id: \.id) { person in
                    Text((person.nickname.isEmpty ? person.deviceName : person.nickname) + (person.you ? "（你）" : ""))
                    if person.id == model.session.peer.participants?.controlling { hint("当前持有控制权") }
                }
                Text("本机权限").font(.headline); hint(model.session.peer.permissions.sorted().joined(separator: " · "))
            }
            SessionCard {
                SessionNavigationRow(title: "获取控制权", enabled: allowed(Caps.CONTROL) && !model.session.peer.controlHeld, arrow: false) { model.watch(false) }
                SessionNavigationRow(title: "释放控制权", enabled: allowed(Caps.CONTROL) && model.session.peer.controlHeld, arrow: false) { model.watch(true) }
                SessionNavigationRow(title: "请求本次控制", enabled: allowed(Caps.CONTROL) && !model.session.peer.controlHeld, arrow: false) { model.run { try await model.session.requestControl(true, ask: true); model.watchOnly = false; model.updateGate() } }
            }
        }
    }
    private var peripherals: some View {
        Group {
            SessionCard { nav("键盘", .keyboard, subtitle: String(model.peripherals.keyboards.count)); nav("鼠标", .mouse, subtitle: String(model.peripherals.mice.count)) }
            SessionCard {
                SessionToggle(title: "麦克风", value: Binding(get: { model.session.peer.microphoneOn }, set: microphone), enabled: allowed(Caps.MICROPHONE))
                SessionToggle(title: "在【操作】顶部快捷栏显示", value: preference(\.microphoneShortcut))
            }
        }
    }
    private var keyboard: some View {
        Group {
            SessionCard { Text("已连接键盘").font(.headline); deviceNames(model.peripherals.keyboards, empty: "未检测到外接键盘") }
            SessionCard {
                Text("按键替代").font(.headline)
                SessionToggle(title: "右 Ctrl = Win", value: preference(\.rightCtrlAsGui))
                SessionToggle(title: "Alt + Caps = Alt + Tab", value: preference(\.altCapsAsAltTab))
                SessionToggle(title: "右 Alt = Esc", value: preference(\.rightAltAsEscape))
                hint("iOS 保留的系统快捷键可能由系统优先处理。")
            }
        }
    }
    private var mouse: some View {
        Group {
            SessionCard { Text("已连接鼠标").font(.headline); deviceNames(model.peripherals.mice, empty: "未检测到外接鼠标") }
            SessionCard {
                SessionToggle(title: "捕获外接鼠标", value: preference(\.immersiveMouse), subtitle: "仅在会话前台且持有控制权时，将外接鼠标原始移动、按键和滚轮转发至远端。")
                SessionSlider(title: "鼠标灵敏度", value: Double(model.preferences.mouseSensitivity), range: 20...200, step: 5, format: { "\(Int($0))%" }) { value in model.updatePreferences { $0.mouseSensitivity = Int(value) } }
            }
        }
    }
    private var more: some View {
        Group {
            SessionCard { SessionNavigationRow(title: "文件传输", icon: "folder", enabled: allowed(Caps.FILES)) { model.setPanel(.files) } }
            if model.pipSupported && model.remote.purpose == .desktop {
                SessionCard { SessionNavigationRow(title: model.pipActive ? "退出小窗模式" : "小窗模式", icon: "pip.enter", enabled: model.track != nil, arrow: false) { model.togglePiP() } }
            }
            SessionCard { nav("网络状态", .network, subtitle: metric(model.session.qos.rttMs, unit: " ms"), icon: "wifi") }
            SessionCard { SessionToggle(title: "批注工具条", value: Binding(get: { model.panel == .annotations }, set: { model.setPanel($0 ? .annotations : .none) }), enabled: allowed(Caps.ANNOTATION) && model.session.peer.features.contains(FppFeature.ANNOTATION)) }
            SessionCard { SessionToggle(title: "使用安全中转连接", value: Binding(get: { model.session.peer.relayOnly }, set: { enabled in model.run { try await model.session.setRelayOnly(enabled) } }), enabled: model.session.peer.canForceRelay, subtitle: "远控卡顿时，可尝试开启以优化远控体验，仅本次远控生效。") }
            SessionCard { nav("自动隐藏工具栏", .toolbar, subtitle: model.preferences.toolbarVisibility == .neverHide ? "不自动隐藏" : "全局隐藏", icon: "rectangle.compress.vertical") }
            SessionCard { nav("高级选项", .advanced, icon: "slider.horizontal.3") }
            SessionCard { nav("操控指南", .guide, icon: "questionmark.circle") }
        }
    }
    private var network: some View {
        Group {
            SessionCard {
                Label(model.network.latencyLabel, systemImage: "wifi").font(.system(size: 17, weight: .medium)).foregroundColor(SessionStyle.severity(model.network.signalSeverity)).padding(.vertical, 8)
                ForEach(model.network.rows(), id: \.title) { row in HStack(alignment: .top) { Text(row.title).foregroundColor(.gray); Spacer(); Text(row.title == "低延迟解码" ? "VideoToolbox / WebRTC 默认策略" : row.value).multilineTextAlignment(.trailing) }.font(.system(size: 12, design: .monospaced)) }
            }
            SessionCard { SessionToggle(title: "常驻显示网络状态", value: preference(\.showNetworkHud)) }
        }
    }
    private var toolbar: some View { SessionCard {
        SessionNavigationRow(title: "全局隐藏 · 5 秒无操作后自动收起", selected: model.preferences.toolbarVisibility == .globalHide, arrow: false) { model.updatePreferences { $0.toolbarVisibility = .globalHide } }
        SessionNavigationRow(title: "不自动隐藏 · 始终展开快捷栏", selected: model.preferences.toolbarVisibility == .neverHide, arrow: false) { model.updatePreferences { $0.toolbarVisibility = .neverHide } }
    } }
    private var advanced: some View {
        SessionCard {
            Text("视频编码").font(.headline)
            let choices = availableVideoCodecs(local: model.session.videoCodecs, limits: model.session.peer.stream?.limits?.codecs ?? [])
            SessionSegments(labels: choices.map { $0 == Fpp.Codec.h264.rawValue ? "H.264" : $0 == Fpp.Codec.av1.rawValue ? "AV1" : "自动" }, selected: choices.firstIndex(of: settings?.codec ?? 0) ?? 0, enabled: viewAllowed) { index in model.codec(choices[index] == Fpp.Codec.h264.rawValue ? .h264 : choices[index] == Fpp.Codec.av1.rawValue ? .av1 : nil) }
            SessionToggle(title: "观影模式", value: Binding(get: { settings?.cinema ?? false }, set: { model.stream(Fpp.StreamRequest(cinema: $0)) }), enabled: viewAllowed)
            SessionToggle(title: "显示远端光标", value: Binding(get: { model.wantsCursor }, set: model.cursor), enabled: viewAllowed)
            Text("弱网策略").font(.headline)
            SessionSegments(labels: ["先降码率", "先降帧率"], selected: settings?.weakNetwork == Fpp.WeakNetwork.frameRate.rawValue ? 1 : 0, enabled: viewAllowed) { model.stream(Fpp.StreamRequest(weakNetwork: $0 == 0 ? Fpp.WeakNetwork.bitrate.rawValue : Fpp.WeakNetwork.frameRate.rawValue)) }
            Divider(); Text("桌面音频码率（kbps）").font(.headline)
            let rates: [UInt32] = [64, 128, 192, 256]
            SessionSegments(labels: rates.map { String($0) }, selected: rates.firstIndex(of: model.session.peer.audio?.kbps ?? 0) ?? -1, enabled: allowed(Caps.AUDIO)) { index in model.run { try await model.session.display.audio(rates[index]) } }
        }
    }
    private var system: some View {
        Group {
            SessionCard {
                SessionNavigationRow(title: "锁定桌面", icon: "lock", enabled: controlling, arrow: false) { model.system(.lock) }; Divider()
                SessionNavigationRow(title: "重启电脑", icon: "arrow.clockwise", enabled: model.canPower, arrow: false) { model.ask(.reboot) }; Divider()
                SessionNavigationRow(title: "关机", icon: "power", enabled: model.canPower, arrow: false) { model.ask(.shutdown) }
            }
            SessionCard {
                SessionNavigationRow(title: "任务管理器", icon: "list.bullet.rectangle", enabled: controlling, arrow: false) { model.system(.taskManager) }; Divider()
                SessionNavigationRow(title: "Ctrl + Alt + Del", icon: "keyboard", enabled: controlling, arrow: false) { model.system(.sas) }
            }
        }
    }
    private var guide: some View {
        Group {
            guideCard("屏幕触控与多指手势", "单指可点击或拖动。原生触控由远端应用处理多指操作；鼠标回退时双指同向滑动滚动内容。直触模式可开启虚拟鼠标盘，支持拖动、收起及关闭。\n\n双指捏合缩放；放大后双指同向移动平移画面，点击倍率胶囊复位。三指轻点打开键盘，三指横划切屏。")
            guideCard("鼠标指针模式", "单指滑动相对移动指针，并同步远端绝对坐标。轻点左键、双指轻点右键、双指滑动滚轮；快速双击并保持第二次按住可拖动。底部按键栏中央握柄可拖动，鼠标盘支持锁拖、收起及关闭。")
            guideCard("快捷栏与悬浮球", "悬浮球可拖动并吸附四边，位置自动保存，闲置 2 秒后淡化。点击悬浮球一步展开快捷栏并打开控制中心。快捷栏横屏固定在右侧、竖屏固定在底部，展开和收起不改变画面大小。点击【操作】打开或关闭控制中心；键盘、显示桌面、所有窗口需要控制权。\n\n多屏时点击【屏 n/N】切屏；右侧快捷栏上下滑动切屏，底部快捷栏左右滑动切屏。关闭控制中心后，快捷栏会按自动隐藏策略收起，可在【更多】调整。")
            guideCard("外接键鼠与电脑键盘", "在【外设】查看外接键鼠、调整鼠标捕获与按键替代。iOS 系统保留的快捷键可能无法转发。电脑键盘自动选择紧凑、横屏或平板布局；修饰键可粘滞，点【清除】释放。组合键支持点选构造与手动编辑。")
        }
    }
    private func guideCard(_ title: String, _ text: String) -> some View { SessionCard { Text(title).font(.headline); hint(text) } }
    private func hint(_ text: String) -> some View { Text(text).font(.system(size: 12)).foregroundColor(.white.opacity(0.55)).fixedSize(horizontal: false, vertical: true) }
    private func deviceNames(_ names: [String], empty: String) -> some View { ForEach(Array((names.isEmpty ? [empty] : names).enumerated()), id: \.offset) { _, name in hint(name) } }
    private func nav(_ title: String, _ page: DrawerPage, subtitle: String? = nil, icon: String? = nil, enabled: Bool = true) -> some View { SessionNavigationRow(title: title, subtitle: subtitle, icon: icon, enabled: enabled) { model.open(page) } }
    private func preference<T>(_ path: WritableKeyPath<RemotePreferences, T>) -> Binding<T> { Binding(get: { model.preferences[keyPath: path] }, set: { value in model.updatePreferences { $0[keyPath: path] = value } }) }
    private func allowed(_ capability: String) -> Bool { model.session.peer.permissions.contains(capability) }
    private func microphone(_ enabled: Bool) { model.run { try await model.session.setMicrophone(enabled) } }
    private func qualityWire(_ quality: SessionJSON.Quality) -> Int32 { [SessionJSON.Quality.auto: Fpp.Quality.auto, .low: .low, .standard: .standard, .high: .high, .ultra: .ultra, .custom: .custom][quality]!.rawValue }
    private func qualityJson(_ quality: Fpp.Quality) -> SessionJSON.Quality { switch quality { case .low: return .low; case .standard: return .standard; case .high: return .high; case .ultra: return .ultra; case .custom: return .custom; default: return .auto } }
    private func quick(_ title: String, _ icon: String, selected: Bool = false, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) { VStack(spacing: 6) { Image(systemName: icon).font(.system(size: 24)); Text(title).font(.system(size: 11)) }.frame(width: 68, height: 68).background(selected ? SessionStyle.blue : SessionStyle.color(0xFF444A54)).cornerRadius(14) }.buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.48)
    }
}

@MainActor struct SessionSlider: View {
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String
    var endpoints: (String, String)? = nil
    var preview: ((Double) -> String)? = nil
    let commit: (Double) -> Void
    @State private var draft: Double?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text(title); Spacer(); Text(format(draft ?? value)).font(.caption).foregroundColor(.gray) }
            Slider(value: Binding(get: { min(max(draft ?? value, range.lowerBound), range.upperBound) }, set: { draft = $0 }), in: range, step: step, onEditingChanged: { editing in if !editing { if let draft { commit(draft) }; draft = nil } })
            if let endpoints { HStack { Text(endpoints.0); Spacer(); Text(endpoints.1) }.font(.system(size: 11)).foregroundColor(.gray) }
            if let preview { Text(preview(draft ?? value)).font(.system(size: 12)).foregroundColor(.gray) }
        }
    }
}
