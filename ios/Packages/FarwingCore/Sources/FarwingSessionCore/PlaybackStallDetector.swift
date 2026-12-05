import Foundation

public enum StallReason: Sendable { case decodeStall, renderStall }
public struct PlaybackCounters: Equatable, Sendable {
    public var packets: Int64, decoded: Int64, rendered: Int64
    public init(packets: Int64,decoded: Int64,rendered: Int64) { self.packets = packets; self.decoded = decoded; self.rendered = rendered }
}
public func shouldMonitorPlayback(playing: Bool,pip: Bool,resumed: Bool,hasVideo: Bool,rendered: Bool,surfaceReady: Bool,switching: Bool) -> Bool {
    playing && !pip && resumed && hasVideo && rendered && surfaceReady && !switching
}
public struct PlaybackStallDetector: Sendable {
    private var previous: PlaybackCounters?, lastSample: Int64 = 0, decodeSince: Int64?, renderSince: Int64?, lastPacket: Int64 = 0, lastDecoded: Int64 = 0, packetsWithoutDecode: Int64 = 0, decodedWithoutRender: Int64 = 0
    public init() {}
    public mutating func sample(nowMs: Int64,enabled: Bool,counters: PlaybackCounters?) -> StallReason? {
        guard enabled,let counters else { reset(); return nil }; let old = previous; previous = counters
        guard let old,nowMs >= lastSample,counters.packets >= old.packets,counters.decoded >= old.decoded,counters.rendered >= old.rendered else {
            decodeSince = nil; renderSince = nil; packetsWithoutDecode = 0; decodedWithoutRender = 0; lastSample = nowMs; return nil
        }
        lastSample = nowMs
        if counters.decoded > old.decoded || nowMs-lastPacket > 1500 { decodeSince = nil; packetsWithoutDecode = 0 }
        if counters.decoded == old.decoded && counters.packets > old.packets { if decodeSince == nil { decodeSince = nowMs }; packetsWithoutDecode += counters.packets-old.packets }
        if counters.packets > old.packets { lastPacket = nowMs }
        if counters.rendered > old.rendered || nowMs-lastDecoded > 1500 { renderSince = nil; decodedWithoutRender = 0 }
        if counters.rendered == old.rendered && counters.decoded > old.decoded { if renderSince == nil { renderSince = nowMs }; decodedWithoutRender += counters.decoded-old.decoded }
        if counters.decoded > old.decoded { lastDecoded = nowMs }
        if let since = decodeSince,nowMs-since >= 3000,packetsWithoutDecode >= 15 { return .decodeStall }
        if let since = renderSince,nowMs-since >= 3000,decodedWithoutRender >= 5 { return .renderStall }; return nil
    }
    public mutating func reset() { previous = nil; decodeSince = nil; renderSince = nil; packetsWithoutDecode = 0; decodedWithoutRender = 0 }
}
public struct FirstFrameGate: Sendable {
    public private(set) var generation: Int64 = 0, surfaceEpoch: Int64 = 0, ready = false, hasFrame = false
    public init() {}
    @discardableResult public mutating func bind() -> Int64 { generation += 1; hasFrame = false; ready = false; return generation }
    public mutating func surface(available: Bool) { surfaceEpoch += 1; ready = available; hasFrame = false }
    public mutating func rendered(token: Int64,surface: Int64) -> Bool {
        guard ready,token == generation,surface == surfaceEpoch,!hasFrame else { return false }; hasFrame = true; return true
    }
}
