import Foundation
import FarwingProtocol

public func formatBitrateMbps(_ kbps: Int) -> String {
    let value = min(max(kbps, 500), 50_000)
    return value % 1000 == 0 ? "\(value/1000) Mbps" : metric(Double(value)/1000, unit: " Mbps", decimals: 1)
}
public func snapBitrateKbps(_ kbps: Int) -> Int { min(max((min(max(kbps, 500), 50_000)+250)/500*500, 500), 50_000) }
public enum DisplayQualityPreset: CaseIterable, Sendable {
    case auto, low, standard, high, ultra
    public var quality: Fpp.Quality { switch self { case .auto: return .auto; case .low: return .low; case .standard: return .standard; case .high: return .high; case .ultra: return .ultra } }
    public var title: String { switch self { case .auto: return "自动"; case .low: return "流畅"; case .standard: return "标准"; case .high: return "高清"; case .ultra: return "超清" } }
    public var subtitle: String { self == .auto ? "--" : formatBitrateMbps(referenceKbps) }
    private var referenceKbps: Int { switch self { case .auto: return 8000; case .low: return 2000; case .standard: return 6000; case .high: return 12000; case .ultra: return 24000 } }
    public var label: String { title + "\n" + subtitle }
    public func trafficMbPerMinute(measuredKbps: Double?) -> Double {
        let actual = measuredKbps.flatMap { self == .auto && $0.isFinite && $0 > 0 ? $0 : nil }
        return mobileTrafficMbPerMinute(actual ?? Double(referenceKbps))
    }
    public static func fromCode(_ code: Int32?) -> Self? { allCases.first { $0.quality.rawValue == code } }
}
public struct VirtualDisplayPreset: Equatable, Sendable {
    public var width: UInt32, height: UInt32, currentDevice: Bool
    public init(width: UInt32, height: UInt32, currentDevice: Bool = false) { self.width = width; self.height = height; self.currentDevice = currentDevice }
    public var label: String { "\(width)×\(height)" + (currentDevice ? "（本机分辨率）" : "") }
}
public func virtualDisplayPresets(deviceWidth: Int, deviceHeight: Int) -> [VirtualDisplayPreset] {
    let w = deviceWidth & ~1, h = deviceHeight & ~1
    let defaults: [(UInt32, UInt32)] = [(1280,720),(1920,1080),(2560,1440),(3840,2160)]
    var values: [VirtualDisplayPreset] = []
    if (2...16384).contains(w) && (2...16384).contains(h) { values.append(.init(width: UInt32(w), height: UInt32(h), currentDevice: true)) }
    for (x,y) in defaults where !values.contains(where: { $0.width == x && $0.height == y }) { values.append(.init(width: x, height: y)) }
    return values
}
