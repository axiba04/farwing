import SwiftUI
import FarwingProtocol
import FarwingSessionCore

@MainActor private final class AnnotationDraft: ObservableObject {
    @Published var ink: UInt32 = 0xfff54b5a
    @Published var width: Float = 4
    @Published var erasing = false
    @Published private(set) var active: Fpp.Stroke?
    @Published private(set) var pending: [Fpp.StrokeId: Fpp.Stroke] = [:]
    private weak var model: SessionViewModel?
    private var nextId = UInt32.random(in: 1...0x7fffffff)
    private var sent = 0
    private var lastFlush: TimeInterval = 0
    private var tail: Task<Void, Never>?
    private var queued = 0
    private var hidden = Set<Fpp.StrokeId>()
    init(_ model: SessionViewModel) { self.model = model }
    func move(_ point: CGPoint) {
        guard let model, let box = model.viewport, box.containsPoint(x: point.x, y: point.y), let normal = try? box.normalize(x: point.x, y: point.y) else { return }
        let value = Fpp.AnnotationPoint(x: Float(normal.x), y: Float(normal.y))
        if erasing {
            let strokes = model.annotation.strokes.merging(pending) { _, last in last }
            if let hit = strokes.first(where: { key, stroke in key.screen == box.screenId && !hidden.contains(key) && stroke.points.contains { hypot(Double($0.x - value.x)*box.width, Double($0.y - value.y)*box.height) < 22 } }) {
                let key = hit.key; hidden.insert(key)
                enqueue { engine in try await engine.erase(id: key.id, screen: key.screen) }
            }; return
        }
        if active == nil { nextId &+= 1; if nextId == 0 { nextId = 1 }; active = Fpp.Stroke(id: nextId, screen: box.screenId, points: [], width: width, color: ink); sent = 0 }
        guard active?.screen == box.screenId, (active?.points.count ?? 0) < AnnotationEngine.maxPoints else { return }
        active?.points.append(value)
        if ProcessInfo.processInfo.systemUptime - lastFlush > 0.08 { flush() }
    }
    @discardableResult private func flush() -> Bool {
        guard let stroke = active, stroke.points.count > sent else { return true }
        let remaining = Array(stroke.points.dropFirst(sent))
        guard enqueue({ engine in for start in stride(from: 0, to: remaining.count, by: 64) { var part = stroke; part.points = Array(remaining[start..<min(start+64, remaining.count)]); try await engine.draw(part) } }) else { return false }
        sent = stroke.points.count; lastFlush = ProcessInfo.processInfo.systemUptime; return true
    }
    func finish() {
        guard let stroke = active else { hidden.removeAll(); return }
        guard flush(), enqueue({ engine in try await engine.commitStroke(id: stroke.id, screen: stroke.screen) }) else { cancel(); return }
        active = nil; sent = 0
        let key = Fpp.StrokeId(id: stroke.id, screen: stroke.screen); pending[key] = stroke
        let completion = tail; Task { [weak self] in await completion?.value; self?.pending[key] = nil }
        hidden.removeAll()
    }
    func cancel() { if let stroke = active { enqueue(force: true) { try await $0.erase(id: stroke.id, screen: stroke.screen, recordHistory: false) } }; active = nil; sent = 0; hidden.removeAll() }
    func resetLocal() { active = nil; pending.removeAll(); sent = 0; hidden.removeAll() }
    func undo() { finish(); enqueue { try await $0.undo() } }
    func redo() { finish(); enqueue { try await $0.redo() } }
    func clear() { finish(); enqueue { try await $0.clear() } }
    func board() { finish(); guard let model, let screen = model.screen else { return }; let color: UInt32? = model.annotation.boards[screen.id] == nil ? 0xfff8fafc : nil; enqueue { try await $0.board(screen: screen.id, color: color) } }
    func close() { finish(); let completion = tail; Task { [weak model] in await completion?.value; model?.setPanel(.none) } }
    @discardableResult private func enqueue(force: Bool = false, _ operation: @escaping @Sendable (AnnotationEngine) async throws -> Void) -> Bool {
        guard let model, force || queued < 128 else { model?.toast("批注同步繁忙，请稍候"); return false }
        let engine = model.session.annotation, generation = model.annotation.resetCount, before = tail; queued += 1
        tail = Task { [weak self, weak model] in
            await before?.value; defer { self?.queued -= 1 }
            guard engine.state.value?.resetCount == generation else { return }
            do { try await operation(engine) } catch { model?.toast("批注同步失败，请检查连接") }
        }
        return true
    }
}

@MainActor struct AnnotationOverlayView: View {
    @ObservedObject var model: SessionViewModel
    let editing: Bool
    @StateObject private var draft: AnnotationDraft
    init(model: SessionViewModel, editing: Bool) {
        self.model = model
        self.editing = editing
        _draft = StateObject(wrappedValue: AnnotationDraft(model))
    }
    var body: some View {
        ZStack(alignment: .top) {
            canvas
                .allowsHitTesting(editing)
            if editing {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach([UInt32(0xfff54b5a),0xff3a7bfc,0xfff5c542,0xff36c788,0xffffffff], id: \.self) { color in Button { draft.finish(); draft.ink = color; draft.erasing = false } label: { Circle().fill(SessionStyle.color(color)).frame(width: 24,height: 24).overlay(Circle().stroke(.white.opacity(draft.ink == color ? 1 : 0),lineWidth: 2)) }.accessibilityLabel("画笔颜色") }
                        Menu("线宽 \(Int(draft.width))") { ForEach([Float(2),4,8,12], id: \.self) { width in Button("\(Int(width))") { draft.finish(); draft.width = width } } }
                        Button(draft.erasing ? "画笔" : "橡皮") { draft.finish(); draft.erasing.toggle() }
                        Button("白板", action: draft.board)
                        Button("撤销", action: draft.undo).disabled(!model.annotation.canUndo)
                        Button("重做", action: draft.redo).disabled(!model.annotation.canRedo)
                        Button("清空", action: draft.clear)
                        Button("完成", action: draft.close)
                    }.font(.caption).padding(12).background(SessionStyle.toolbar).cornerRadius(14)
                }.padding(8).foregroundColor(.white)
            }
        }
        .onChange(of: editing) { active in if !active { draft.finish() } }
        .onChange(of: model.screen?.id) { _ in draft.cancel() }
        .onChange(of: model.annotation.resetCount) { _ in draft.resetLocal() }
        .onDisappear { draft.cancel() }
    }
    @ViewBuilder private var canvas: some View {
        let drawing = Canvas { context, _ in
            guard let box = model.viewport else { return }
            context.clip(to: Path(CGRect(x: box.left, y: box.top, width: box.width, height: box.height)))
            if let board = model.annotation.boards[box.screenId] { context.fill(Path(CGRect(x: box.left, y: box.top, width: box.width, height: box.height)), with: .color(SessionStyle.color(board))) }
            let strokes = model.annotation.strokes.merging(draft.pending) { _, last in last }.values.filter { $0.screen == box.screenId } + (draft.active.map { [$0] } ?? [])
            for stroke in strokes {
                guard let first = stroke.points.first else { continue }; let start = box.project(x: Double(first.x), y: Double(first.y))
                let width = max(1, Double(stroke.width)*box.width/Double(max(model.screen?.width ?? 1,1)))
                if stroke.points.count == 1 { context.fill(Path(ellipseIn: CGRect(x: start.x-width/2, y: start.y-width/2, width: width, height: width)), with: .color(SessionStyle.color(stroke.color))) }
                else { var path = Path(); path.move(to: CGPoint(x: start.x,y: start.y)); for point in stroke.points.dropFirst() { let projected = box.project(x: Double(point.x), y: Double(point.y)); path.addLine(to: CGPoint(x: projected.x,y: projected.y)) }; context.stroke(path, with: .color(SessionStyle.color(stroke.color)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)) }
            }
        }
        if editing {
            drawing.contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 0).onChanged { draft.move($0.location) }.onEnded { _ in draft.finish() })
        } else {
            drawing
        }
    }
}
