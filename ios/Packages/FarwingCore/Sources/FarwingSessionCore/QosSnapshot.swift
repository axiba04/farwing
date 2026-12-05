// Field model mirrored from Android QosMonitor.kt. Regenerate with Tools/generate-qos.mjs.
import Foundation
public enum QosWarning: String, Codable, Sendable { case mobileHighBitrate, highRtt, highPacketLoss, decodeLag }
public struct QosSnapshot: Equatable, Sendable {
    public var rttMs: Double?
    public var lossPercent: Double?
    public var jitterMs: Double?
    public var incomingKbps: Double?
    public var availableKbps: Double?
    public var receiveFps: Double?
    public var decodeFps: Double?
    public var renderFps: Double?
    public var decodeDelayMs: Double?
    public var droppedFrames: UInt32
    public var width: Int?
    public var height: Int?
    public var codec: String?
    public var localCandidateType: String?
    public var remoteCandidateType: String?
    public var videoPacketsReceived: Int64?
    public var videoFramesDecoded: Int64?
    public var frameDelayMs: Double?
    public var decoderImplementation: String?
    public var hardwareDecoder: Bool?
    public var relayProtocol: String?
    public var lan: Bool
    public var warnings: Set<QosWarning>
    public init(rttMs: Double? = nil, lossPercent: Double? = nil, jitterMs: Double? = nil, incomingKbps: Double? = nil, availableKbps: Double? = nil, receiveFps: Double? = nil, decodeFps: Double? = nil, renderFps: Double? = nil, decodeDelayMs: Double? = nil, droppedFrames: UInt32 = 0, width: Int? = nil, height: Int? = nil, codec: String? = nil, localCandidateType: String? = nil, remoteCandidateType: String? = nil, videoPacketsReceived: Int64? = nil, videoFramesDecoded: Int64? = nil, frameDelayMs: Double? = nil, decoderImplementation: String? = nil, hardwareDecoder: Bool? = nil, relayProtocol: String? = nil, lan: Bool = false, warnings: Set<QosWarning> = []) {
        self.rttMs = rttMs
        self.lossPercent = lossPercent
        self.jitterMs = jitterMs
        self.incomingKbps = incomingKbps
        self.availableKbps = availableKbps
        self.receiveFps = receiveFps
        self.decodeFps = decodeFps
        self.renderFps = renderFps
        self.decodeDelayMs = decodeDelayMs
        self.droppedFrames = droppedFrames
        self.width = width
        self.height = height
        self.codec = codec
        self.localCandidateType = localCandidateType
        self.remoteCandidateType = remoteCandidateType
        self.videoPacketsReceived = videoPacketsReceived
        self.videoFramesDecoded = videoFramesDecoded
        self.frameDelayMs = frameDelayMs
        self.decoderImplementation = decoderImplementation
        self.hardwareDecoder = hardwareDecoder
        self.relayProtocol = relayProtocol
        self.lan = lan
        self.warnings = warnings
    }
}
