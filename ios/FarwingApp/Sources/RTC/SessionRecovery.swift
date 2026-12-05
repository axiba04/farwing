import Foundation

enum SessionWait: Equatable { case signaling, answer, ice, disconnected, channels, video
    var timeout: Int64 { switch self { case .signaling: return 45_000; case .answer: return 40_000; case .ice: return 20_000; case .disconnected: return 5_000; case .channels: return 12_000; case .video: return 8_000 } }
}
enum RecoveryAction: Hashable { case codec, relay, ice, end }
struct SessionRecovery {
    private var attempted = Set<RecoveryAction>()
    func waiting(link: Bool, answer: Bool, connected: Bool, disconnected: Bool, channels: Bool, videoPending: Bool) -> SessionWait? {
        if !link { return .signaling }; if !answer { return .answer }; if !connected { return disconnected ? .disconnected : .ice }
        if !channels { return .channels }; return videoPending ? .video : nil
    }
    func next(_ wait: SessionWait, inbound: Bool, canSwitchCodec: Bool, canRelay: Bool) -> RecoveryAction {
        if wait == .signaling || wait == .answer { return .end }
        if wait == .video && inbound && canSwitchCodec && !attempted.contains(.codec) { return .codec }
        if canRelay && !attempted.contains(.relay) { return .relay }
        if wait == .video && canSwitchCodec && !attempted.contains(.codec) { return .codec }
        if !attempted.contains(.ice) && (wait != .video || !inbound) { return .ice }; return .end
    }
    mutating func started(_ action: RecoveryAction) { attempted.insert(action) }
    mutating func playing() { attempted.removeAll() }
}
