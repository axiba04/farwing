import Foundation
import FarwingProtocol

public struct StatsValue: Equatable, Sendable {
    public var id: String, type: String, members: [String: JSONValue]
    public init(id: String, type: String, members: [String: JSONValue]) { self.id = id; self.type = type; self.members = members }
    public func number(_ key: String) -> Double? { if case .number(let text) = members[key], let n = Double(text), n.isFinite { return n }; return nil }
    public func text(_ key: String) -> String? { members[key]?.stringValue }
}
public struct StatsSample: Equatable, Sendable {
    public var timestampUs: Double, values: [StatsValue]
    public init(timestampUs: Double, values: [StatsValue]) { self.timestampUs = timestampUs; self.values = values }
}
public struct QosCalculator: Sendable {
    private var previous: (source: StatsValue, timestamp: Double, rendered: Int64?)?
    public init() {}
    public mutating func update(_ sample: StatsSample, activeMid: String? = nil, renderedFrames: Int64? = nil, mobile: Bool = false) -> QosSnapshot {
        let stats = Dictionary(sample.values.map { ($0.id,$0) }, uniquingKeysWith: { _,last in last })
        func get(_ id: String?) -> StatsValue? { id.flatMap { stats[$0] } }
        let inbound = sample.values.filter { $0.type == "inbound-rtp" && ($0.text("kind") ?? $0.text("mediaType")) == "video" }
        let video = inbound.first { activeMid != nil && $0.text("mid") == activeMid } ?? inbound.max { ($0.number("bytesReceived") ?? 0) < ($1.number("bytesReceived") ?? 0) }
        let stream = video ?? sample.values.first { $0.type == "inbound-rtp" && $0.text("kind") == "audio" }
        let transport = get(stream?.text("transportId")) ?? sample.values.first { $0.type == "transport" }
        let pair = get(transport?.text("selectedCandidatePairId")) ?? sample.values.first { $0.type == "candidate-pair" && $0.text("state") == "succeeded" && $0.members["nominated"] == .bool(true) }
        let local = get(pair?.text("localCandidateId")), remote = get(pair?.text("remoteCandidateId"))
        let localType = local?.text("candidateType"), remoteType = remote?.text("candidateType")
        let old = previous.flatMap { $0.source.id == stream?.id ? $0 : nil }
        let seconds = old.flatMap { let dt = (sample.timestampUs-$0.timestamp)/1_000_000; return dt > 0 ? dt : nil }
        previous = stream.map { ($0,sample.timestampUs,renderedFrames) }
        func delta(_ key: String) -> Double? { guard let a = old?.source.number(key), let b = stream?.number(key), b >= a else { return nil }; return b-a }
        func rate(_ key: String) -> Double? { seconds.flatMap { time in delta(key).map { $0/time } } }
        let decoded = delta("framesDecoded"), emitted = delta("jitterBufferEmittedCount"), received = delta("packetsReceived"), lost = delta("packetsLost")
        let loss: Double? = received.flatMap { r in lost.flatMap { l in r+l > 0 ? l*100/(r+l) : nil } }
        let rtt = pair?.number("currentRoundTripTime").map { $0*1000 }, incoming = rate("bytesReceived").map { $0*0.008 }
        let render: Double?
        if let seconds, let renderedFrames, let before = old?.rendered { render = Double(max(renderedFrames-before,0))/seconds } else { render = rate("framesRendered") }
        let receive = rate("framesReceived"), decode = rate("framesDecoded") ?? stream?.number("framesPerSecond")
        var warnings: Set<QosWarning> = []
        if mobile && (incoming ?? 0) >= 12_000 { warnings.insert(.mobileHighBitrate) }
        if (rtt ?? 0) >= 150 { warnings.insert(.highRtt) }; if (loss ?? 0) >= 3 { warnings.insert(.highPacketLoss) }
        if let receive, let decode, receive-decode >= 8 { warnings.insert(.decodeLag) }
        let hardware: Bool? = { if case .bool(let value) = video?.members["powerEfficientDecoder"] { return value }; return nil }()
        let relay = [local,remote].compactMap { $0 }.first { $0.text("candidateType") == "relay" }
        return QosSnapshot(rttMs: rtt, lossPercent: loss, jitterMs: stream?.number("jitter").map { $0*1000 }, incomingKbps: incoming,
            availableKbps: pair?.number("availableIncomingBitrate").map { $0/1000 }, receiveFps: receive, decodeFps: decode, renderFps: render,
            decodeDelayMs: decoded.flatMap { n in n > 0 ? delta("totalDecodeTime").map { $0*1000/n } : nil },
            droppedFrames: UInt32(clamping: Int64(min(delta("framesDropped") ?? 0,Double(UInt32.max)))),
            width: stream?.number("frameWidth").map { Int(clamping: Int64(min(max($0,0),Double(Int32.max)))) },
            height: stream?.number("frameHeight").map { Int(clamping: Int64(min(max($0,0),Double(Int32.max)))) },
            codec: get(stream?.text("codecId"))?.text("mimeType").map { $0.split(separator: "/", maxSplits: 1).last.map(String.init) ?? $0 },
            localCandidateType: localType, remoteCandidateType: remoteType,
            videoPacketsReceived: video?.number("packetsReceived").flatMap(Self.safeInt64), videoFramesDecoded: video?.number("framesDecoded").flatMap(Self.safeInt64),
            frameDelayMs: emitted.flatMap { n in n > 0 ? delta("jitterBufferDelay").map { $0*1000/n } : nil },
            decoderImplementation: video?.text("decoderImplementation"), hardwareDecoder: hardware,
            relayProtocol: relay?.text("relayProtocol") ?? relay?.text("protocol"),
            lan: localType == "host" && remoteType == "host" && Self.privateAddress(local?.text("address") ?? local?.text("ip")) && Self.privateAddress(remote?.text("address") ?? remote?.text("ip")), warnings: warnings)
    }
    private static func safeInt64(_ value: Double) -> Int64? { value >= 0 && value < Double(Int64.max) ? Int64(value) : nil }
    public static func privateAddress(_ address: String?) -> Bool {
        guard let value = address?.lowercased() else { return false }
        let parts = value.split(separator: ".", omittingEmptySubsequences: false).compactMap { Int($0) }
        if parts.count == 4 && parts.allSatisfy({ (0...255).contains($0) }) {
            return [10,127].contains(parts[0]) || parts[0] == 192 && parts[1] == 168 || parts[0] == 172 && (16...31).contains(parts[1]) || parts[0] == 169 && parts[1] == 254
        }
        return value.contains(":") && (["fc","fd","fe8","fe9","fea","feb"].contains { value.hasPrefix($0) } || value == "::1")
    }
}
public actor QosMonitor {
    public nonisolated let snapshot = EventStream<QosSnapshot>(initial: QosSnapshot())
    private var job: Task<Void, Never>?
    private let sample: @Sendable () async throws -> StatsSample?
    private let publish: @Sendable (Fpp.ReceiverStats) async throws -> Void
    private let activeMid: @Sendable () -> String?, renderedFrames: @Sendable () -> Int64?, mobile: @Sendable () -> Bool
    public init(sample: @escaping @Sendable () async throws -> StatsSample?, publish: @escaping @Sendable (Fpp.ReceiverStats) async throws -> Void,
                activeMid: @escaping @Sendable () -> String? = { nil }, renderedFrames: @escaping @Sendable () -> Int64? = { nil }, mobile: @escaping @Sendable () -> Bool = { false }) {
        self.sample = sample; self.publish = publish; self.activeMid = activeMid; self.renderedFrames = renderedFrames; self.mobile = mobile
    }
    public func start() { guard job == nil else { return }; job = Task { await run() } }
    public func close() { job?.cancel(); job = nil }
    private func run() async {
        var calculator = QosCalculator(), ticks = 0; var dropped: UInt64 = 0
        while !Task.isCancelled {
            do {
                try await sleepMilliseconds(500)
                let report = try await withThrowingTaskGroup(of: StatsSample?.self) { group in
                    group.addTask { try await self.sample() }; group.addTask { try await sleepMilliseconds(450); return nil }
                    defer { group.cancelAll() }; return try await group.next()!
                }
                guard let report else { continue }
                let current = calculator.update(report, activeMid: activeMid(), renderedFrames: renderedFrames(), mobile: mobile())
                snapshot.emit(current); dropped += UInt64(current.droppedFrames); ticks += 1
                if ticks % 2 == 0 {
                    let value = Fpp.ReceiverStats(receiveFps: Float(current.receiveFps ?? 0), decodeFps: Float(current.decodeFps ?? 0), renderFps: Float(current.renderFps ?? 0), decodeDelayMs: Float(current.decodeDelayMs ?? 0), droppedFrames: UInt32(clamping: dropped))
                    dropped = 0; try await publish(value)
                }
            } catch { if Task.isCancelled { return } }
        }
    }
}
