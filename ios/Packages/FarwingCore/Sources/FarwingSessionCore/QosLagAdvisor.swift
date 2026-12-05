import Foundation

public enum LagAdvice: Sendable { case network, decode, mobileData
    public func message(_ qos: QosSnapshot) -> String {
        switch self {
        case .network: return "网络波动（RTT \(metric(qos.rttMs, unit: "ms")) · 丢包 \(metric(qos.lossPercent, unit: "%", decimals: 1))）"
        case .decode: return "本机解码落后，建议降低分辨率或帧率"
        case .mobileData: return "当前使用移动网络且码率较高"
        }
    }
}
public enum QosSeverity: Int, Comparable, Sendable { case normal, amber, red
    public static func <(lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
public func rttSeverity(_ ms: Double?) -> QosSeverity { severity(ms, amber: 80, red: 150) }
public func lossSeverity(_ percent: Double?) -> QosSeverity { severity(percent, amber: 1, red: 3) }
private func severity(_ value: Double?, amber: Double, red: Double) -> QosSeverity {
    guard let value, value.isFinite else { return .normal }; return value >= red ? .red : value >= amber ? .amber : .normal
}
public func decodeSeverity(_ qos: QosSnapshot) -> QosSeverity {
    guard qos.warnings.contains(.decodeLag) else { return .normal }; return (qos.receiveFps ?? 0)-(qos.decodeFps ?? 0) >= 15 ? .red : .amber
}
public struct QosLagAdvisor: Sendable {
    public private(set) var advice: LagAdvice?
    private var candidate: LagAdvice?, hits = 0, normal = 0, since: Int64 = 0, lastSample: Int64?, ignoredUntil = Int64.min
    public init() {}
    public mutating func sample(_ qos: QosSnapshot, nowMs: Int64) -> LagAdvice? {
        if lastSample == nowMs { return advice }; if let lastSample, nowMs < lastSample { reset() }; lastSample = nowMs
        if nowMs < ignoredUntil { return nil }
        let next: LagAdvice? = !qos.warnings.isDisjoint(with: [.highPacketLoss,.highRtt]) ? .network : qos.warnings.contains(.decodeLag) ? .decode : qos.warnings.contains(.mobileHighBitrate) ? .mobileData : nil
        if let next {
            normal = 0; if candidate != next { candidate = next; hits = 0; since = nowMs }; hits += 1
            if hits >= 3 || nowMs-since >= 1500 { advice = next }
        } else { candidate = nil; hits = 0; normal += 1; if normal >= 2 { advice = nil } }
        return advice
    }
    public mutating func ignore(nowMs: Int64) { reset(); ignoredUntil = nowMs+30_000 }
    public mutating func reset() { advice = nil; candidate = nil; hits = 0; normal = 0; lastSample = nil }
}
