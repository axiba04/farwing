import SwiftUI
import Combine
import FarwingProtocol
import FarwingSessionCore

@MainActor struct SessionScreenView: View {
    let remote: RemoteSession
    @EnvironmentObject private var app: AppContainer
    @EnvironmentObject private var repository: FarwingRepository
    @EnvironmentObject private var coordinator: SessionCoordinator
    var body: some View { SessionContentView(remote: remote, repository: repository, coordinator: coordinator).environmentObject(app) }
}

@MainActor private struct SessionContentView: View {
    @StateObject private var model: SessionViewModel
    @ObservedObject private var transfers: SessionTransferManager
    @EnvironmentObject private var app: AppContainer
    @Environment(\.scenePhase) private var phase
    init(remote: RemoteSession, repository: FarwingRepository, coordinator: SessionCoordinator) {
        _model = StateObject(wrappedValue: SessionViewModel(remote: remote, repository: repository, coordinator: coordinator))
        _transfers = ObservedObject(wrappedValue: remote.transfers)
    }
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                VStack(spacing: 0) {
                    stage
                    if model.panel == .keyboard { KeyboardSheetView(model: model, size: geometry.size).frame(maxHeight: min(420, max(130, geometry.size.height*0.58))) }
                }
                if model.panel == .controls || model.panel == .files { panel(in: geometry.size) }
                VStack {
                    if let message = model.message { Text(message).font(.system(size: 13)).foregroundColor(.white).padding(12).background(SessionStyle.dialog).cornerRadius(12).padding(.horizontal, 24).allowsHitTesting(false) }
                    Spacer()
                }.padding(.top, 10)
                SessionConfirmDialog(model: model, transfers: transfers)
            }.animation(.easeInOut(duration: 0.19), value: model.panel)
        }.background(Color.black).foregroundColor(.white)
            .modifier(SessionSafeArea(avoid: model.preferences.avoidCutout))
            .statusBarHidden().persistentSystemOverlays(.hidden)
            .onAppear { model.start(); model.screenChanged() }.onDisappear { model.stopUI() }
            .onChange(of: phase) { value in model.foreground(value == .active); if value == .background { transfers.allowBackground() } }
            .onChange(of: model.screen?.id) { _ in model.screenChanged() }
            .onChange(of: model.session.controlReady) { _ in model.updateGate() }
            .onChange(of: model.session.peer.controlHeld) { _ in model.updateGate() }
            .onChange(of: model.session.state) { state in if state != .playing { model.firstRendered = false }; model.updateToolbar() }
            .onChange(of: model.session.feedback) { value in if let value { model.toast(value); model.session.feedback = nil } }
            .onChange(of: app.notice?.id) { _ in if let notice = app.notice { model.toast(notice.message); app.notice = nil } }
    }
    private var stage: some View {
        GeometryReader { area in
            ZStack {
                MetalVideoStage(track: model.track, screenId: model.screen?.id ?? 0, viewport: model.viewport, fill: model.displayPreference.fillScreen, rendered: model.rendered)
                SessionGestureOverlay(model: model)
                ParticipantPointersView(model: model)
                if model.panel == .annotations { AnnotationOverlayView(model: model) }
                if model.panel == .none {
                    if model.hasControl { MouseFloatingControlsView(model: model, size: area.size) }
                    FloatingToolbarView(model: model, size: area.size)
                }
                if model.preferences.showNetworkHud && model.session.state == .playing && model.panel != .files {
                    VStack { Spacer(); HStack { Spacer(); QosHudOverlayView(model: model) } }
                }
                VStack {
                    if model.session.state != .playing || model.track == nil {
                        Text(status).font(.system(size: 13)).padding(10).background(SessionStyle.toolbar).cornerRadius(10)
                        if model.session.state.ended { Button("关闭会话") { model.run { await model.coordinator.stop(id: model.remote.id) } }.buttonStyle(.borderedProminent) }
                        else if model.panel == .none { Button("断开连接") { model.ask(.disconnect) }.font(.caption) }
                    } else if !model.firstRendered { Text("正在渲染画面…").font(.caption).padding(8).background(SessionStyle.toolbar).cornerRadius(10).allowsHitTesting(false) }
                    if zoomCapsuleVisible(model.transform.zoom) && model.panel == .none {
                        Button(zoomCapsuleLabel(model.transform.zoom), action: model.resetZoom).font(.system(size: 12, weight: .medium)).padding(.horizontal, 13).padding(.vertical, 8).background(SessionStyle.toolbar).clipShape(Capsule()).accessibilityLabel("画面缩放 \(model.transform.zoom) 倍，点击复位")
                    }
                    Spacer()
                }.padding(.top, 12)
            }.clipped().onAppear { model.resize(area.size) }.onChange(of: area.size) { model.resize($0) }
        }
    }
    private var status: String {
        if model.session.state != .playing { return model.session.state.title }
        if model.remote.purpose == .files { return "文件传输通道已就绪" }
        if model.remote.purpose == .audio { return "桌面音频已连接" }
        return model.session.peer.permissions.contains(Caps.VIEW) ? "正在等待画面…" : "远端未授予观看权限"
    }
    private func panel(in size: CGSize) -> some View {
        let side = UIDevice.current.userInterfaceIdiom == .pad || size.width > size.height
        return ZStack(alignment: side ? .trailing : .bottom) {
            Color.black.opacity(0.25).onTapGesture { model.setPanel(.none) }
            Group { if model.panel == .controls { ControlDrawerView(model: model) } else { FileTransferSheetView(model: model, transfers: transfers) } }
                .frame(width: side ? min(430, size.width*0.55) : size.width, height: side ? size.height : min(650, size.height*0.88))
                .transition(.move(edge: side ? .trailing : .bottom))
        }
    }
}
@MainActor private struct SessionSafeArea: ViewModifier {
    let avoid: Bool
    @ViewBuilder func body(content: Content) -> some View { if avoid { content } else { content.ignoresSafeArea(.container) } }
}
