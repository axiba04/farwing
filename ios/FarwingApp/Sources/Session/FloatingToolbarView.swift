import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor struct FloatingToolbarView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    @State private var drag = CGSize.zero
    @State private var suppressTapUntil: TimeInterval = 0
    @State private var faded = false
    @State private var fadeJob: Task<Void, Never>?
    private let handle: CGFloat = 40
    private var edge: ToolbarDockEdge { ToolbarDockEdge(rawValue: model.preferences.toolbarDockEdge) ?? .right }
    private var vertical: Bool { edge == .left || edge == .right }
    private var origin: CGPoint {
        let p = toolbarDockPosition(edge: edge, ratio: model.preferences.toolbarDockRatio, size: Int(handle), width: Int(size.width), height: Int(size.height), edgeGap: 8)
        return CGPoint(x: min(max(CGFloat(p.x) + drag.width, 0), max(0, size.width-handle)), y: min(max(CGFloat(p.y) + drag.height, 0), max(0, size.height-handle)))
    }
    var body: some View {
        ZStack(alignment: .topLeading) {
            if model.toolbar.state == .collapsed {
                Button { guard ProcessInfo.processInfo.systemUptime >= suppressTapUntil else { return }; model.tapHandle() } label: {
                    Image(systemName: "slider.horizontal.3").font(.system(size: 20)).frame(width: handle, height: handle)
                        .background(SessionStyle.color(0xCC1E232B)).clipShape(Circle())
                        .overlay(Circle().stroke(SessionStyle.color(0x55FFFFFF), lineWidth: 1/UIScreen.main.scale))
                }.buttonStyle(.plain).opacity(faded ? 0.55 : 1).accessibilityLabel("展开快捷栏，拖动可停靠四边")
                    .position(x: origin.x+handle/2, y: origin.y+handle/2)
                    .simultaneousGesture(DragGesture(minimumDistance: 6).onChanged { value in
                        fadeJob?.cancel(); faded = false; drag = value.translation; suppressTapUntil = ProcessInfo.processInfo.systemUptime+0.3
                    }.onEnded { _ in
                        let dock = resolveToolbarDock(x: Float(origin.x), y: Float(origin.y), size: Int(handle), width: Int(size.width), height: Int(size.height), edgeGap: 8)
                        withAnimation(.easeOut(duration: 0.2)) { model.updatePreferences { $0.toolbarDockEdge = dock.edge.rawValue; $0.toolbarDockRatio = dock.ratio }; drag = .zero }; scheduleFade()
                    })
            } else if model.toolbar.state == .expanded {
                rail.frame(width: vertical ? 60 : size.width, height: vertical ? size.height : 56)
                    .background(SessionStyle.color(0xD914181F))
                    .simultaneousGesture(DragGesture(minimumDistance: 30).onEnded { value in
                        model.interact(); if abs(value.translation.height) >= 48 && abs(value.translation.height) > abs(value.translation.width) { model.switchScreen(value.translation.height < 0 ? 1 : -1) }
                    })
                    .position(x: vertical ? (edge == .right ? size.width-30 : 30) : size.width/2, y: vertical ? size.height/2 : (edge == .bottom ? size.height-28 : 28))
            }
        }.foregroundColor(.white).onAppear(perform: scheduleFade)
            .onChange(of: model.toolbar.state) { _ in scheduleFade() }.onDisappear { fadeJob?.cancel() }
    }
    @ViewBuilder private var rail: some View {
        if vertical { VStack(spacing: 0) { indicator; buttons } }
        else { HStack(spacing: 0) { indicator; buttons } }
    }
    @ViewBuilder private var indicator: some View {
        let screens = model.session.peer.displays?.displays ?? []
        if screens.count > 1 {
            Button("屏 \((screens.firstIndex { $0.id == model.screen?.id } ?? 0)+1)/\(screens.count) ↕") { model.interact(); model.switchScreen() }
                .font(.system(size: 10)).frame(width: vertical ? 60 : 62, height: vertical ? 32 : 56)
        }
    }
    private var buttons: some View {
        Group {
            item("操作", "slider.horizontal.3", selected: model.panel == .controls) { model.tapOperations() }
            item("键盘", "keyboard") { model.setPanel(.keyboard) }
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
@MainActor struct MouseFloatingControlsView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    @State private var expanded = false
    @State private var locked = false
    @State private var wheelOffset = CGSize.zero
    @State private var barOffset = CGSize.zero
    @State private var draggingWheel = CGSize.zero
    @State private var draggingBar = CGSize.zero
    private var layout: MouseControlsLayout { resolveMouseControlsLayout(mode: model.preferences.mode(), mouseButtons: model.preferences.mouseButtons, virtualMouse: model.preferences.virtualMouse, keyboard: model.panel == .keyboard, drawer: model.panel == .controls, files: model.panel == .files, annotations: model.panel == .annotations) }
    var body: some View {
        ZStack {
            if layout == .pointerBarAndWheel {
                HStack(spacing: 1) {
                    HeldMouseButton(title: "左键", model: model, button: RemoteInputEngine.left, drag: true)
                    tap("双击") { click(RemoteInputEngine.left, times: 2) }
                    Image(systemName: "ellipsis").frame(width: 22, height: 44).contentShape(Rectangle()).gesture(DragGesture().onChanged { draggingBar = $0.translation }.onEnded { barOffset = clamped(CGSize(width: barOffset.width + $0.translation.width, height: barOffset.height + $0.translation.height), base: CGPoint(x: size.width/2, y: size.height - 30), extent: CGSize(width: min(300, size.width - 12), height: 44)); draggingBar = .zero }).accessibilityLabel("拖动鼠标按键栏")
                    HeldMouseButton(title: "右键", model: model, button: RemoteInputEngine.right)
                    HeldMouseButton(title: "中键", model: model, button: RemoteInputEngine.middle)
                    tap(locked ? "释放" : "锁拖") { toggleLock() }.foregroundColor(locked ? .yellow : .white)
                }.font(.system(size: 11)).background(SessionStyle.toolbar).cornerRadius(14).frame(maxWidth: 300)
                    .position(x: size.width/2 + barOffset.width + draggingBar.width, y: size.height - 30 + barOffset.height + draggingBar.height)
            }
            if layout != .none {
                disc.position(x: size.width - 76 + wheelOffset.width + draggingWheel.width, y: size.height/2 + wheelOffset.height + draggingWheel.height)
            }
        }.foregroundColor(.white)
            .onAppear { expanded = layout == .touchVirtualDisc }
            .onChange(of: layout) { value in release(); expanded = value == .touchVirtualDisc }
            .onDisappear { release() }
    }
    private var disc: some View {
        VStack(spacing: 4) {
            if expanded {
                HStack { Text("鼠标").font(.caption); Spacer(); Button("×") { model.updatePreferences { if layout == .touchVirtualDisc { $0.virtualMouse = false } else { $0.mouseButtons = false } } }.font(.title3).accessibilityLabel("关闭鼠标控件") }
                wheel
                HStack(spacing: 2) { HeldMouseButton(title: "左", model: model, button: RemoteInputEngine.left, drag: true); HeldMouseButton(title: "右", model: model, button: RemoteInputEngine.right) }
                HStack { HeldMouseButton(title: "中", model: model, button: RemoteInputEngine.middle); tap(locked ? "释放" : "锁拖") { toggleLock() } }
            } else { Button { expanded = true } label: { Image(systemName: "computermouse").frame(width: 70, height: 34) }.accessibilityLabel("展开虚拟鼠标") }
            HStack { Button("=") { expanded.toggle() }.accessibilityLabel("展开或收起鼠标盘"); Image(systemName: "circle.grid.2x2.fill").frame(width: 42, height: 26).contentShape(Rectangle()).gesture(DragGesture().onChanged { draggingWheel = $0.translation }.onEnded { wheelOffset = clamped(CGSize(width: wheelOffset.width + $0.translation.width, height: wheelOffset.height + $0.translation.height), base: CGPoint(x: size.width - 76, y: size.height/2), extent: CGSize(width: 112, height: expanded ? 205 : 74)); draggingWheel = .zero }).accessibilityLabel("拖动鼠标盘") }
        }.padding(9).frame(width: 112).background(SessionStyle.toolbar).cornerRadius(22)
    }
    private var wheel: some View {
        HStack { tap("↑") { scroll(120) }; Text("滚轮").font(.system(size: 10)).frame(height: 32).gesture(DragGesture(minimumDistance: 3).onChanged { value in let step = value.translation.height - wheelDrag; wheelDrag = value.translation.height; scroll(Int32(clamping: Int(-step * 3))) }.onEnded { _ in wheelDrag = 0 }); tap("↓") { scroll(-120) } }.background(Color.white.opacity(0.08)).cornerRadius(12)
    }
    @State private var wheelDrag: CGFloat = 0
    private func tap(_ title: String, action: @escaping () -> Void) -> some View { Button { UISelectionFeedbackGenerator().selectionChanged(); action() } label: { Text(title).frame(minWidth: 32, minHeight: 36) }.buttonStyle(.plain) }
    private func click(_ button: UInt32, times: Int = 1) { let box = model.viewport; model.inputQueue.send { input in for _ in 0..<times { try await input.mouse(owner: "floating-click", button: button, down: true, viewport: box); try await input.mouse(owner: "floating-click", button: button, down: false) } } }
    private func scroll(_ dy: Int32) { guard dy != 0 else { return }; UISelectionFeedbackGenerator().selectionChanged(); model.inputQueue.send { try await $0.wheel(dx: 0, dy: dy) } }
    private func toggleLock() { locked.toggle(); let down = locked, box = model.viewport; model.inputQueue.send { try await $0.mouse(owner: "drag-lock", button: RemoteInputEngine.left, down: down, viewport: box) } }
    private func release() { locked = false; model.inputQueue.send { try await $0.mouse(owner: "drag-lock", button: RemoteInputEngine.left, down: false) } }
    private func clamped(_ value: CGSize, base: CGPoint, extent: CGSize) -> CGSize {
        CGSize(width: min(max(base.x + value.width, extent.width/2 + 6), max(extent.width/2 + 6, size.width - extent.width/2 - 6)) - base.x, height: min(max(base.y + value.height, extent.height/2 + 6), max(extent.height/2 + 6, size.height - extent.height/2 - 6)) - base.y)
    }
}

@MainActor struct HeldMouseButton: View {
    let title: String
    @ObservedObject var model: SessionViewModel
    let button: UInt32
    var drag = false
    @State private var held = false
    @State private var translation = CGSize.zero
    var body: some View {
        Text(title).font(.system(size: 11)).frame(minWidth: 32, minHeight: 40).background(held ? Color.white.opacity(0.18) : .clear).cornerRadius(7).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let box = model.viewport, drag = drag, button = button
                if !held { held = true; UIImpactFeedbackGenerator(style: .light).impactOccurred(); model.inputQueue.send { if drag { try await $0.floatingLeft(phase: .down, viewport: box) } else { try await $0.mouse(owner: "button-\(button)", button: button, down: true, viewport: box) } } }
                else if drag { let dx = value.translation.width - translation.width, dy = value.translation.height - translation.height, sensitivity = model.preferences.mouseSensitivity; model.inputQueue.send { try await $0.floatingLeft(phase: .move, dx: dx, dy: dy, viewport: box, sensitivity: sensitivity) } }
                translation = value.translation
            }.onEnded { _ in release() }).onDisappear { release() }.accessibilityLabel(title)
    }
    private func release() { guard held else { return }; held = false; translation = .zero; let drag = drag, button = button; model.inputQueue.send { if drag { try await $0.floatingLeft(phase: .up) } else { try await $0.mouse(owner: "button-\(button)", button: button, down: false) } } }
}
