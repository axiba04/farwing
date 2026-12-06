import FarwingProtocol

public enum SessionToolbarState: Sendable { case expanded, collapsed, hidden }
public struct SessionToolbarStateMachine: Sendable {
    public static let autoHideMs: Int64 = 5_000, outsideDelayMs: Int64 = 450
    private var playing = false, obstructed = false, expanded = true
    private var mode = ToolbarVisibility.globalHide
    public private(set) var panelOpen = false
    public private(set) var collapseAt: Int64?
    public var state: SessionToolbarState { !playing || obstructed ? .hidden : expanded ? .expanded : .collapsed }
    public init() {}
    public mutating func update(now: Int64, playing: Bool, mode: ToolbarVisibility, panelOpen: Bool, keyboard: Bool = false, files: Bool = false, annotations: Bool = false, pip: Bool = false) {
        let obstructed = keyboard || files || annotations || pip
        if self.playing == playing && self.obstructed == obstructed && self.mode == mode && self.panelOpen == panelOpen { return }
        if !self.playing || panelOpen || mode == .neverHide { expanded = true }
        self.playing = playing; self.obstructed = obstructed; self.mode = mode; self.panelOpen = panelOpen; interact(now: now)
    }
    public mutating func tapHandle(now: Int64, openPanel: Bool = false) {
        guard state == .collapsed else { return }
        if openPanel { setPanelOpen(true, now: now) }
        else { expanded = true; interact(now: now) }
    }
    public mutating func tapOperations(now: Int64) { if state == .expanded { setPanelOpen(!panelOpen, now: now) } }
    public mutating func tapOutside(now: Int64) { if panelOpen && state == .expanded { setPanelOpen(false, now: now, delay: Self.outsideDelayMs) } }
    public mutating func interact(now: Int64) { scheduleCollapse(now: now, delay: Self.autoHideMs) }
    public mutating func tick(now: Int64) { if let deadline = collapseAt, now >= deadline { expanded = false; collapseAt = nil } }
    private mutating func setPanelOpen(_ open: Bool, now: Int64, delay: Int64 = autoHideMs) { panelOpen = open; expanded = true; scheduleCollapse(now: now, delay: delay) }
    private mutating func scheduleCollapse(now: Int64, delay: Int64) { collapseAt = state == .expanded && !panelOpen && mode == .globalHide ? now + delay : nil }
}
