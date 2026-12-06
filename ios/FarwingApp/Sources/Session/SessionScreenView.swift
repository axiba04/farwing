import SwiftUI
import Combine
import FarwingProtocol
import FarwingSessionCore

@MainActor struct SessionScreenView: View {
    let remote: RemoteSession
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var coordinator: SessionCoordinator
    var body: some View { SessionContentView(remote: remote, repository: repository, coordinator: coordinator).id(remote.id).environmentObject(app) }
}

@MainActor private struct SessionContentView: View {
    @StateObject private var model: SessionViewModel
    @ObservedObject private var transfers: SessionTransferManager
    @State private var windowReference = SessionWindowReference()
    @EnvironmentObject private var app: AppContainer
    @Environment(\.scenePhase) private var phase
    init(remote: RemoteSession, repository: FarwingRepository, coordinator: SessionCoordinator) {
        _model = StateObject(wrappedValue: SessionViewModel(remote: remote, repository: repository, coordinator: coordinator))
        _transfers = ObservedObject(wrappedValue: remote.transfers)
    }
    var body: some View {
        GeometryReader { geometry in
            let placement = sessionToolbarPlacement(state: model.toolbar.state, panel: model.panel, pipActive: model.pipActive, size: geometry.size, tablet: UIDevice.current.userInterfaceIdiom == .pad, safeArea: geometry.safeAreaInsets)
            let railInsets = sessionToolbarReservedInsets(placement)
            ZStack {
                VStack(spacing: 0) {
                    stage(reservedInsets: railInsets)
                    if model.panel == .keyboard && !model.pipActive { KeyboardSheetView(model: model, size: geometry.size) }
                }.padding(.bottom, model.keyboardHeight)
                if model.panel == .controls && !model.pipActive { controlDrawerOverlay(in: CGSize(width: max(0, geometry.size.width-railInsets.trailing), height: max(0, geometry.size.height-railInsets.bottom)), landscape: geometry.size.width > geometry.size.height).padding(railInsets) }
                if model.panel == .files && !model.pipActive { FileTransferSheetView(model: model, transfers: transfers).transition(.move(edge: .bottom)) }
                if (model.panel == .none || model.panel == .controls) && !model.pipActive { FloatingToolbarView(model: model, size: geometry.size, safeArea: geometry.safeAreaInsets) }
                VStack {
                    if let message = model.message { Text(message).font(.system(size: 13)).foregroundColor(.white).padding(12).background(SessionStyle.dialog).cornerRadius(12).padding(.horizontal, 24).allowsHitTesting(false) }
                    Spacer()
                }.padding(.top, 10)
                SessionConfirmDialog(model: model, transfers: transfers)
            }.background(SessionWindowReader(reference: windowReference).allowsHitTesting(false))
                .animation(.easeInOut(duration: 0.19), value: model.panel)
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
                    guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                    let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25
                    let localFrame = windowReference.window.map { $0.convert(frame, from: $0.screen.coordinateSpace) } ?? frame
                    withAnimation(.easeOut(duration: duration)) { model.keyboardHeight = keyboardOverlap(frame: localFrame, container: geometry.frame(in: .global)) }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in withAnimation(.easeOut(duration: 0.2)) { model.keyboardHeight = 0 } }
        }.background(Color.black).foregroundColor(.white)
            .ignoresSafeArea(.keyboard)
            .modifier(SessionSafeArea(avoid: model.preferences.avoidCutout))
            .statusBarHidden().persistentSystemOverlays(.hidden)
            .onAppear { model.start(); model.screenChanged() }.onDisappear { model.stopUI() }
            .onChange(of: phase) { value in model.foreground(value == .active); if value == .background { transfers.allowBackground() } }
            .onChange(of: model.screen?.id) { _ in model.screenChanged() }
            .onChange(of: model.session.controlReady) { _ in model.updateGate() }
            .onChange(of: model.session.peer.controlHeld) { _ in model.updateGate() }
            .onChange(of: model.session.state) { state in if state != .playing { model.firstRendered = false; model.resetLag() }; model.updateToolbar() }
            .onChange(of: model.session.feedback) { value in if let value { model.toast(value); model.session.feedback = nil } }
            .onChange(of: app.notice?.id) { _ in if let notice = app.notice { model.toast(notice.message); app.notice = nil } }
    }
    private func stage(reservedInsets: EdgeInsets) -> some View {
        GeometryReader { area in
            ZStack {
                MetalVideoStage(track: model.track, screenId: model.screen?.id ?? 0, viewport: model.viewport, fill: model.displayPreference.fillScreen, paused: model.pipActive || phase != .active, rendered: model.rendered, onVideoSize: model.videoSize)
                PiPSourceViewAnchor(manager: model.pip)
                SessionGestureOverlay(model: model, reservedInsets: reservedInsets)
                ParticipantPointersView(model: model)
                if model.panel == .annotations || model.annotation.shown { AnnotationOverlayView(model: model, editing: model.panel == .annotations) }
                if model.panel == .none && !model.pipActive {
                    if model.hasControl { MouseFloatingControlsView(model: model, size: area.size, reservedInsets: reservedInsets) }
                }
                if model.preferences.showNetworkHud && model.session.state == .playing && model.panel != .files && !model.pipActive {
                    VStack { Spacer(); HStack { Spacer(); QosHudOverlayView(model: model, reservedInsets: reservedInsets) } }
                }
                if model.session.state != .playing || model.track == nil { connectionCard }
                VStack {
                    if model.session.state == .playing && model.track != nil && !model.firstRendered { Text("正在渲染画面…").font(.caption).padding(8).background(SessionStyle.toolbar).cornerRadius(10).allowsHitTesting(false) }
                    if let advice = model.lagAdvice, model.session.state == .playing, model.panel == .none {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(advice.message(model.session.qos)).font(.system(size: 12))
                            HStack {
                                if advice == .network && model.session.peer.canForceRelay && !model.session.peer.relayOnly { Button("使用安全中转") { model.reconnect(relay: true) } }
                                else { Button("显示设置") { model.setPanel(.controls); model.open(.display) } }
                                Spacer(); Button("忽略", action: model.ignoreLag)
                            }.font(.caption)
                        }.padding(12).background(SessionStyle.toolbar).cornerRadius(12).padding(.horizontal, 16)
                    }
                    if zoomCapsuleVisible(model.transform.zoom) && model.panel == .none {
                        Button(zoomCapsuleLabel(model.transform.zoom), action: model.resetZoom).font(.system(size: 12, weight: .medium)).padding(.horizontal, 13).padding(.vertical, 8).background(SessionStyle.toolbar).clipShape(Capsule()).accessibilityLabel("画面缩放 \(model.transform.zoom) 倍，点击复位")
                    }
                    Spacer()
                }.padding(.top, 12)
            }.clipped().onAppear { model.resize(area.size) }.onChange(of: area.size) { model.resize($0) }
        }
    }
    private var connectionCard: some View {
        VStack(spacing: 16) {
            if model.session.state != .playing && !model.session.state.ended { ProgressView().tint(.white) }
            Text(status).font(.system(size: 15)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if model.session.state.ended {
                Button("重新连接") { model.reconnect() }.buttonStyle(.borderedProminent)
                if model.session.peer.canForceRelay { Button("使用安全中转") { model.reconnect(relay: true) } }
                Button("关闭会话") { model.run { await model.coordinator.stop(id: model.remote.id) } }
            } else { Button("断开连接") { model.ask(.disconnect) }.buttonStyle(.bordered) }
        }.padding(24).frame(maxWidth: 330).background(SessionStyle.color(0xE814181F)).cornerRadius(16).padding(20)
    }
    private var status: String {
        if model.session.state != .playing { return model.session.state.title }
        if model.remote.purpose == .files { return "文件传输通道已就绪" }
        if model.remote.purpose == .audio { return "桌面音频已连接" }
        return model.session.peer.permissions.contains(Caps.VIEW) ? "正在等待画面…" : "远端未授予观看权限"
    }
    private func controlDrawerOverlay(in size: CGSize, landscape: Bool) -> some View {
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        let width = landscape ? min(430, size.width * 0.55) : (tablet ? min(520, size.width) : size.width)
        return ZStack(alignment: landscape ? .trailing : .bottom) {
            Color.black.opacity(0.25).onTapGesture { model.dismissControls() }
            ControlDrawerView(model: model)
                .frame(width: width, height: landscape ? size.height : min(650, size.height*0.88))
                .transition(.move(edge: landscape ? .trailing : .bottom))
        }
    }
}
@MainActor private final class SessionWindowReference { weak var window: UIWindow? }
@MainActor private struct SessionWindowReader: UIViewRepresentable {
    let reference: SessionWindowReference
    func makeUIView(context: Context) -> Probe { Probe(reference: reference) }
    func updateUIView(_ view: Probe, context: Context) {}
    final class Probe: UIView {
        let reference: SessionWindowReference
        init(reference: SessionWindowReference) { self.reference = reference; super.init(frame: .zero); isUserInteractionEnabled = false }
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
        override func didMoveToWindow() { super.didMoveToWindow(); reference.window = window }
    }
}
@MainActor private struct SessionSafeArea: ViewModifier {
    let avoid: Bool
    @ViewBuilder func body(content: Content) -> some View { if avoid { content } else { content.ignoresSafeArea(.container) } }
}
