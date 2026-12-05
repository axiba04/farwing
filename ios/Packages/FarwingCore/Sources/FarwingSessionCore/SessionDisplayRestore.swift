import FarwingProtocol

public struct DisplayRestorePlan: Equatable, Sendable {
    public var target: Int32; public var capture: Bool; public var mode: Fpp.Size?; public var scale: UInt32?
    public init(target: Int32, capture: Bool, mode: Fpp.Size? = nil, scale: UInt32? = nil) {
        self.target = target; self.capture = capture; self.mode = mode; self.scale = scale
    }
}
public struct SessionDisplayRestore: Sendable {
    private var consumed = false
    public init() {}
    public mutating func take(ready: Bool, purpose: API.Purpose, watchOnly: Bool, saved: EffectiveDisplayPreference,
                              displays: Fpp.Displays?, permissions: Set<String>, features: Set<String>) -> DisplayRestorePlan? {
        guard !consumed, ready, let displays, !displays.displays.isEmpty else { return nil }; consumed = true
        guard !watchOnly, purpose == .desktop, permissions.contains(Caps.VIEW),
              let target = displays.displays.first(where: { Int($0.id) == (saved.screenId ?? Int(displays.active)) }) else { return nil }
        let configure = permissions.contains(Caps.DISPLAY) && features.contains(FppFeature.DISPLAY_CONFIG)
        let mode = configure ? target.modes.first { $0.width > 0 && $0.height > 0 && $0.width == saved.width && $0.height == saved.height && ($0.width != target.width || $0.height != target.height) } : nil
        let scales: [UInt32] = target.scales.isEmpty ? [100,125,150,175,200] : target.scales
        let scale = saved.scale.flatMap { configure && scales.contains($0) && $0 != target.scale ? $0 : nil }
        return DisplayRestorePlan(target: target.id, capture: target.id != displays.active, mode: mode, scale: scale)
    }
}
