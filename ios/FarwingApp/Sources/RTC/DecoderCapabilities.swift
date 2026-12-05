import Foundation
import FarwingProtocol

enum DecoderCapabilities {
    static func receiveCodec(_ name: String, parameters: [String: String]) -> SessionJSON.Codec? {
        if name.caseInsensitiveCompare("AV1") == .orderedSame,
           parameters["profile"] == nil || parameters["profile"] == "0",
           parameters["tier"] == nil || parameters["tier"] == "0" { return .av1 }
        if name.caseInsensitiveCompare("H264") == .orderedSame, parameters["packetization-mode"] == "1",
           parameters["profile-level-id"]?.range(of: #"^42e0[0-9a-f]{2}$"#, options: .caseInsensitive.union(.regularExpression)) != nil { return .h264 }
        return nil
    }
    static func stream(_ stream: SessionJSON.StreamSettings, decoders: [SessionJSON.Decoder]) -> SessionJSON.StreamSettings {
        var value = stream; value.hdr = false; value.chroma444 = false
        if let codec = value.codec, !decoders.contains(where: { $0.codec == codec }) { value.codec = nil }; return value
    }
}
