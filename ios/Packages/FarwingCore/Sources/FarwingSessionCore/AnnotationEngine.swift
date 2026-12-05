import Foundation
import FarwingProtocol

extension Fpp.StrokeId: Hashable { public func hash(into hasher: inout Hasher) { hasher.combine(id); hasher.combine(screen) } }
public struct AnnotationState: Equatable, Sendable {
    public var shown = false, boards: [Int32:UInt32] = [:], strokes: [Fpp.StrokeId:Fpp.Stroke] = [:], resetCount: Int64 = 0, canUndo = false, canRedo = false
    public init() {}
}
public actor AnnotationEngine {
    public static let maxPoints = 4096
    public nonisolated let state = EventStream<AnnotationState>(initial: .init())
    private let peer: any PeerMessages, changes = AsyncMutex()
    private struct Edit: Sendable { let undo: [Fpp.AnnotationOp], redo: [Fpp.AnnotationOp] }
    private var value = AnnotationState(), undoStack: [Edit] = [], redoStack: [Edit] = [], committed: Set<Fpp.StrokeId> = [], handler: UUID?
    public init(peer: any PeerMessages) { self.peer = peer }
    public func start() async throws {
        guard handler == nil else { return }; handler = try await peer.on(type: .annotation) { [weak self] frame in try await self?.receive(frame) }
    }
    private func receive(_ frame: FppFrame) async throws {
        if case .reset = try Fpp.AnnotationMessage.decode(frame.body).op { clearHistory(); let count = value.resetCount; value = .init(); value.resetCount = count+1; publish() }
        else { try await peer.reject(request: frame,code: "unsupported") }
    }
    public func show(_ shown: Bool) async throws { try await changes.withLock { try await self.perform(.show(shown)) } }
    public func draw(_ delta: Fpp.Stroke) async throws { try Self.validate(delta); try await changes.withLock { try await self.perform(.draw(delta)) } }
    public func put(_ stroke: Fpp.Stroke) async throws { try Self.validate(stroke); try await changes.withLock { try await self.perform(.put(stroke)) } }
    public func board(screen: Int32,color: UInt32?) async throws { try await changes.withLock { try await self.perform(.board(.init(screen: screen,color: color))) } }
    public func restore(_ strokes: [Fpp.Stroke]) async throws { try strokes.forEach(Self.validate); try await changes.withLock { try await self.perform(.restore(.init(strokes: strokes))) } }
    public func commitStroke(id: UInt32,screen: Int32) async throws { try await changes.withLock { await self.commit(id,screen) } }
    private func commit(_ id: UInt32,_ screen: Int32) {
        let key = Fpp.StrokeId(id: id,screen: screen); if let stroke = value.strokes[key], committed.insert(key).inserted { record(Edit(undo: [.erase(key)],redo: [.put(stroke)])); publish() }
    }
    public func erase(id: UInt32,screen: Int32,recordHistory: Bool = true) async throws { try await changes.withLock { try await self.perform(.erase(.init(id: id,screen: screen)),recordHistory: recordHistory) } }
    public func clear() async throws { try await changes.withLock { try await self.perform(.clear(true),recordHistory: true) } }
    private func perform(_ op: Fpp.AnnotationOp, recordHistory: Bool = false) async throws {
        let generation = value.resetCount; _ = try await peer.request(type: .annotation,message: Fpp.AnnotationMessage(op: op))
        guard generation == value.resetCount else { return }
        if recordHistory {
            switch op {
            case .erase(let key): if let stroke = value.strokes[key] { record(Edit(undo: [.put(stroke)],redo: [op])) }
            case .clear:
                if !value.strokes.isEmpty || !value.boards.isEmpty {
                    let strokes = value.strokes.values.sorted { $0.screen == $1.screen ? $0.id < $1.id : $0.screen < $1.screen }
                    var ops: [Fpp.AnnotationOp] = stride(from: 0,to: strokes.count,by: 8).map { .restore(.init(strokes: Array(strokes[$0..<min($0+8,strokes.count)]))) }
                    ops += value.boards.keys.sorted().map { .board(.init(screen: $0,color: value.boards[$0])) }; record(Edit(undo: ops,redo: [op]))
                }
            default: break
            }
        }
        apply(op); publish()
    }
    public func undo() async throws { try await changes.withLock { try await self.replay(undo: true) } }
    public func redo() async throws { try await changes.withLock { try await self.replay(undo: false) } }
    private func replay(undo: Bool) async throws {
        guard let edit = undo ? undoStack.last : redoStack.last else { return }; let generation = value.resetCount, ops = undo ? edit.undo : edit.redo
        for op in ops { guard generation == value.resetCount else { return }; _ = try await peer.request(type: .annotation,message: Fpp.AnnotationMessage(op: op)) }
        guard generation == value.resetCount else { return }
        if undo { undoStack.removeLast(); redoStack.append(edit) } else { redoStack.removeLast(); undoStack.append(edit) }
        ops.forEach(apply); publish()
    }
    private func apply(_ op: Fpp.AnnotationOp) {
        switch op {
        case .show(let shown): if shown { value.shown = true } else { let count = value.resetCount; clearHistory(); value = .init(); value.resetCount = count+1 }
        case .draw(var delta): let key = Fpp.StrokeId(id: delta.id,screen: delta.screen); delta.points = Array(((value.strokes[key]?.points ?? [])+delta.points).suffix(Self.maxPoints)); value.strokes[key] = delta
        case .put(let stroke): value.strokes[.init(id: stroke.id,screen: stroke.screen)] = stroke
        case .erase(let key): value.strokes.removeValue(forKey: key)
        case .clear: value.strokes.removeAll(); value.boards.removeAll()
        case .board(let board): value.boards[board.screen] = board.color
        case .restore(let strokes): for stroke in strokes.strokes { value.strokes[.init(id: stroke.id,screen: stroke.screen)] = stroke }
        default: break
        }
    }
    private func record(_ edit: Edit) { undoStack.append(edit); if undoStack.count > 100 { undoStack.removeFirst() }; redoStack.removeAll() }
    private func clearHistory() { undoStack.removeAll(); redoStack.removeAll(); committed.removeAll() }
    private func publish() { value.canUndo = !undoStack.isEmpty; value.canRedo = !redoStack.isEmpty; state.emit(value) }
    public static func validate(_ stroke: Fpp.Stroke) throws {
        guard stroke.id != 0,stroke.screen >= 0,stroke.width > 0,stroke.width.isFinite,(1...maxPoints).contains(stroke.points.count),stroke.points.allSatisfy({ (0...1).contains($0.x) && (0...1).contains($0.y) }) else { throw WireError.malformed("annotation stroke") }
    }
    public func close() async { if let handler { await peer.removeHandler(type: .annotation,token: handler); self.handler = nil }; clearHistory(); state.finish() }
}
