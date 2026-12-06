import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor struct FloatingToolbarView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    var safeArea: EdgeInsets = EdgeInsets()
    @State private var drag = CGSize.zero
    @State private var suppressTapUntil: TimeInterval = 0
    @State private var faded = false
    @State private var fadeJob: Task<Void, Never>?
    private let handle: CGFloat = 40
    private var edge: ToolbarDockEdge { ToolbarDockEdge(rawValue: model.preferences.toolbarDockEdge) ?? .right }
    private var tablet: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var placement: SessionToolbarPlacement { sessionToolbarPlacement(state: model.toolbar.state, panel: model.panel, pipActive: model.pipActive, size: size, tablet: tablet, safeArea: safeArea) }
    private var usableWidth: CGFloat { max(handle, size.width - safeArea.leading - safeArea.trailing) }
    private var usableHeight: CGFloat { max(handle, size.height - safeArea.top - safeArea.bottom) }
    private var origin: CGPoint {
        let p = toolbarDockPosition(edge: edge, ratio: model.preferences.toolbarDockRatio, size: Int(handle), width: Int(usableWidth), height: Int(usableHeight), edgeGap: 8)
        let minX = safeArea.leading + 4
        let maxX = max(minX, size.width - safeArea.trailing - handle - 4)
        let minY = safeArea.top + 4
        let maxY = max(minY, size.height - safeArea.bottom - handle - 4)
        return CGPoint(x: min(max(safeArea.leading + CGFloat(p.x) + drag.width, minX), maxX), y: min(max(safeArea.top + CGFloat(p.y) + drag.height, minY), maxY))
    }
    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.toolbar.state == .collapsed {
                Button { guard ProcessInfo.processInfo.systemUptime >= suppressTapUntil else { return }; model.tapHandle() } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 20)).frame(width: handle, height: handle)
                        .background(SessionStyle.color(0xCC1E232B)).clipShape(Circle())
                        .overlay(Circle().stroke(SessionStyle.color(0x55FFFFFF), lineWidth: 1/UIScreen.main.scale))
                }.buttonStyle(.plain).opacity(faded ? 0.55 : 1).accessibilityLabel("打开控制中心，拖动可停靠四边")
                    .position(x: origin.x+handle/2, y: origin.y+handle/2)
                    .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { value in
                        fadeJob?.cancel(); faded = false; drag = value.translation; suppressTapUntil = ProcessInfo.processInfo.systemUptime+0.3
                    }.onEnded { _ in
                        let dock = resolveToolbarDock(x: Float(origin.x - safeArea.leading), y: Float(origin.y - safeArea.top), size: Int(handle), width: Int(usableWidth), height: Int(usableHeight), edgeGap: 8)
                        withAnimation(.easeOut(duration: 0.2)) { model.updatePreferences { $0.toolbarDockEdge = dock.edge.rawValue; $0.toolbarDockRatio = dock.ratio }; drag = .zero }; scheduleFade()
                    })
            } else if model.toolbar.state == .expanded {
                rail
            }
        }.foregroundColor(.white).onAppear(perform: scheduleFade)
            .onChange(of: model.toolbar.state) { _ in scheduleFade() }.onDisappear { fadeJob?.cancel() }
    }
    @ViewBuilder private var rail: some View {
        switch placement {
        case .trailing(let width):
            VStack(spacing: 0) { indicator(vertical: true); buttons }
                .padding(.trailing, safeArea.trailing)
                .frame(width: width, height: size.height)
                .background(SessionStyle.color(0xB814181F))
                .overlay(alignment: .leading) { Color.white.opacity(0.12).frame(width: 0.5).allowsHitTesting(false) }
                .simultaneousGesture(screenSwipe(vertical: true))
                .position(x: size.width - width/2, y: size.height/2)
        case .bottom(let height):
            HStack(spacing: 0) { indicator(vertical: false); buttons }
                .padding(.bottom, safeArea.bottom)
                .frame(width: size.width, height: height)
                .background(SessionStyle.color(0xB814181F))
                .overlay(alignment: .top) { Color.white.opacity(0.12).frame(height: 0.5).allowsHitTesting(false) }
                .simultaneousGesture(screenSwipe(vertical: false))
                .position(x: size.width/2, y: size.height - height/2)
        case .none: EmptyView()
        }
    }
    private func screenSwipe(vertical: Bool) -> some Gesture {
        DragGesture(minimumDistance: 30).onEnded { value in
            model.interact()
            let along = vertical ? value.translation.height : value.translation.width
            let across = vertical ? value.translation.width : value.translation.height
            if abs(along) >= 48 && abs(along) > abs(across) { model.switchScreen(along < 0 ? 1 : -1) }
        }
    }
    @ViewBuilder private func indicator(vertical: Bool) -> some View {
        let screens = model.session.peer.displays?.displays ?? []
        if screens.count > 1 {
            Button("屏 \((screens.firstIndex { $0.id == model.screen?.id } ?? 0)+1)/\(screens.count) \(vertical ? "↕" : "↔")") { model.interact(); model.switchScreen() }
                .font(.system(size: 10)).frame(width: vertical ? (tablet ? 72 : 64) : 62, height: vertical ? 32 : 60)
        }
    }
    private var buttons: some View {
        Group {
            item("操作", "slider.horizontal.3", selected: model.panel == .controls) { model.tapOperations() }
            item("键盘", "keyboard", enabled: model.hasControl) { model.setPanel(.keyboard) }
            item("显示桌面", "rectangle", enabled: model.hasControl) { model.setPanel(.none); model.system(.showDesktop) }
            item("所有窗口", "square.on.square", enabled: model.hasControl) { model.setPanel(.none); model.system(.taskView) }
        }
    }
    private func item(_ title: String, _ icon: String, selected: Bool = false, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button { model.interact(); action() } label: {
            VStack(spacing: 6) { Image(systemName: icon).font(.system(size: 22)); Text(title).font(.system(size: 10)) }.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundColor(selected ? SessionStyle.blue : .white).disabled(!enabled).opacity(enabled ? 1 : 0.45)
    }
    private func scheduleFade() {
        fadeJob?.cancel(); faded = false
        guard model.toolbar.state == .collapsed else { return }
        fadeJob = Task { try? await sleepMilliseconds(2_000); guard !Task.isCancelled else { return }; withAnimation(.easeOut(duration: 0.2)) { faded = true } }
    }
}
