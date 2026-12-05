import Foundation
import FarwingProtocol

public func mobileTrafficMbPerMinute(_ kbps: Int) -> Double { mobileTrafficMbPerMinute(Double(min(max(kbps,500),50_000))) }
public func mobileTrafficMbPerMinute(_ kbps: Double) -> Double { kbps*0.0075 }
public func durationLabel(_ seconds: Int64) -> String { let s = max(seconds,0); return String(format: "%02lld:%02lld:%02lld", locale: Locale(identifier: "en_US_POSIX"), s/3600,s/60%60,s%60) }
public func metric(_ value: Double?, unit: String, decimals: Int = 0) -> String {
    guard let value, value.isFinite else { return "—" }
    return String(format: "%.*f%@", locale: Locale(identifier: "en_US_POSIX"), max(0,min(decimals,10)), value, unit)
}
public func routeLabel(_ value: QosSnapshot, forwarded: Bool = false) -> String {
    if forwarded { return "服务器转发" }
    if value.localCandidateType == "relay" || value.remoteCandidateType == "relay" { return value.relayProtocol.map { $0.uppercased()+" 中转" } ?? "中转" }
    if value.lan { return "LAN 直连" }; return value.localCandidateType != nil || value.remoteCandidateType != nil ? "P2P 直连" : "正在测量连接"
}
public func compactRouteLabel(_ value: QosSnapshot, forwarded: Bool = false) -> String {
    if forwarded { return "服务器转发" }
    if value.localCandidateType == "relay" || value.remoteCandidateType == "relay" { return (value.relayProtocol?.uppercased() ?? "UDP") + " relay" }
    if value.lan { return "UDP LAN" }; return value.localCandidateType != nil || value.remoteCandidateType != nil ? "UDP P2P" : "连接待测"
}
public func formatBandwidth(_ kbps: Double?) -> String {
    guard let kbps, kbps.isFinite, kbps >= 0 else { return "—" }
    if kbps < 1 { return metric(kbps*1000,unit: " bps") }; if kbps < 1000 { return metric(kbps,unit: " Kbps",decimals: 1) }
    return metric(kbps/1000,unit: " Mbps",decimals: 1)
}
public func hudRttSeverity(_ ms: Double?) -> QosSeverity { guard let ms, ms.isFinite else { return .normal }; return ms > 150 ? .red : ms >= 100 ? .amber : .normal }
public func hudFrameSeverity(_ ms: Double?) -> QosSeverity { guard let ms, ms.isFinite else { return .normal }; return ms > 60 ? .red : ms > 35 ? .amber : .normal }
public func hudLossSeverity(_ percent: Double?) -> QosSeverity { guard let percent, percent.isFinite else { return .normal }; return percent > 10 ? .red : percent > 5 ? .amber : .normal }
public func hudColor(_ severity: QosSeverity) -> UInt32 { switch severity { case .normal: return 0xDCE2E8F0; case .amber: return 0xEBFA9B16; case .red: return 0xEBFA4B5A } }
/// Telemetry vocabulary only; VideoToolbox configuration belongs to the application adapter.
public enum LowLatencyDecoderStatus: Sendable { case disabled, unsupported, active, fallbackConservative, fallbackStock, pending }
public func lowLatencyDecoderLabel(_ status: LowLatencyDecoderStatus) -> String {
    switch status { case .disabled: return "已关闭"; case .unsupported: return "当前解码器不支持"; case .active: return "已启用"; case .fallbackConservative: return "已降级为保守配置"; case .fallbackStock: return "已回退原始配置"; case .pending: return "等待解码器配置" }
}
public struct NetworkStatusRow: Equatable, Sendable {
    public let title: String, value: String
    public init(_ title: String, _ value: String) { self.title = title; self.value = value }
}
public struct HudLine: Equatable, Sendable { public let text: String, severity: QosSeverity }
public struct SessionNetworkStatus: Sendable {
    public var qos: QosSnapshot, forwarded: Bool, elapsedSeconds: Int64, network: String, track: Fpp.TrackState?
    public var displayRefreshHz: Float?, lowLatencyDecoder: LowLatencyDecoderStatus, stream: Fpp.StreamSettings?
    public init(qos: QosSnapshot, forwarded: Bool, elapsedSeconds: Int64, network: String, track: Fpp.TrackState?, displayRefreshHz: Float? = nil, lowLatencyDecoder: LowLatencyDecoderStatus = .pending, stream: Fpp.StreamSettings? = nil) {
        self.qos = qos; self.forwarded = forwarded; self.elapsedSeconds = elapsedSeconds; self.network = network; self.track = track
        self.displayRefreshHz = displayRefreshHz; self.lowLatencyDecoder = lowLatencyDecoder; self.stream = stream
    }
    public var signalSeverity: QosSeverity { max(hudRttSeverity(qos.rttMs),hudLossSeverity(qos.lossPercent)) }
    public var latencyLabel: String { "网络延时：\(metric(qos.rttMs,unit: "")) ms" }
    public func rows() -> [NetworkStatusRow] {
        let resolution = qos.width.flatMap { w in qos.height.map { "\(w)×\($0)" } } ?? "—"
        let refresh = displayRefreshHz.flatMap { $0.isFinite && $0 > 0 && $0 < Float(Int32.max) ? "\(Int($0.rounded())) Hz" : nil } ?? "—"
        let decoder = qos.hardwareDecoder.map { $0 ? "硬解" : "软解" } ?? qos.decoderImplementation.flatMap { $0.isEmpty ? nil : $0 } ?? "解码待测"
        let codec: String
        switch track?.codec { case 1: codec = "H.264"; case 2: codec = "H.265"; case 3: codec = "AV1"; default: codec = qos.codec ?? "—" }
        let encoder = track.map { $0.hardware ? "硬编" : "软编" } ?? "编码待测"
        let encoding = track.map { [$0.encoder,$0.bit10 ? "10-bit" : "8-bit",$0.chroma444 ? "4:4:4" : "4:2:0",$0.hdr ? "HDR" : "SDR"].filter { !$0.isEmpty }.joined(separator: " · ") } ?? "—"
        return [
            .init("网络延时",metric(qos.rttMs,unit: " ms")), .init("解码延时",metric(qos.decodeDelayMs,unit: " ms",decimals: 1)),
            .init("帧延时（缓冲）",metric(qos.frameDelayMs,unit: " ms",decimals: 1)), .init("接收帧率",metric(qos.receiveFps,unit: " fps")),
            .init("解码帧率",metric(qos.decodeFps,unit: " fps")), .init("渲染帧率",metric(qos.renderFps,unit: " fps")), .init("屏幕刷新率",refresh),
            .init("带宽占用",formatBandwidth(qos.incomingKbps)), .init("丢包率",metric(qos.lossPercent,unit: "%",decimals: 1)),
            .init("连接时长",durationLabel(elapsedSeconds)), .init("加密通道",routeLabel(qos,forwarded: forwarded)),
            .init("编解码器","\(codec) · \(encoder) / \(decoder)"), .init("低延迟解码",lowLatencyDecoderLabel(lowLatencyDecoder)),
            .init("编码模式",encoding), .init("采集方式",track?.capture.isEmpty == false ? track!.capture : "—"), .init("分辨率",resolution), .init("网络类型",network)
        ]
    }
    public func compact() -> String {
        let fps = [qos.renderFps,qos.decodeFps,qos.receiveFps].compactMap { $0 }.first { $0.isFinite }
        var lines = [durationLabel(elapsedSeconds),compactRouteLabel(qos,forwarded: forwarded),metric(fps,unit: "")+" fps",formatBandwidth(qos.incomingKbps),
                     metric(qos.rttMs,unit: "")+" ms",metric(qos.frameDelayMs ?? qos.decodeDelayMs,unit: "")+" ms frm.",metric(qos.lossPercent,unit: "",decimals: 1)+"% loss"]
        if let stream { lines.append(stream.quality == Fpp.Quality.custom.rawValue ? formatBitrateMbps(Int(stream.bitrateKbps)) : DisplayQualityPreset.fromCode(stream.quality)?.title ?? "自动") }
        return lines.joined(separator: "\n")
    }
    public func hudLines() -> [HudLine] {
        compact().components(separatedBy: "\n").enumerated().map { index,text in
            let severity: QosSeverity
            switch index { case 4: severity = hudRttSeverity(qos.rttMs); case 5: severity = hudFrameSeverity(qos.frameDelayMs ?? qos.decodeDelayMs); case 6: severity = hudLossSeverity(qos.lossPercent); default: severity = .normal }
            return HudLine(text: text,severity: severity)
        }
    }
}
