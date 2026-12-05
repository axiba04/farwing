// Ported from android/core-protocol/.../json/session/SessionDtos.kt.
import Foundation

public enum SessionJSON {
    public enum Codec: String, Codable, CaseIterable, Sendable {
        case `h264` = "h264"
        case `hevc` = "hevc"
        case `av1` = "av1"
    }
    public enum Quality: String, Codable, CaseIterable, Sendable {
        case `auto` = "auto"
        case `low` = "low"
        case `standard` = "standard"
        case `high` = "high"
        case `ultra` = "ultra"
        case `custom` = "custom"
    }
    public enum WeakNetwork: String, Codable, CaseIterable, Sendable {
        case `bitrate` = "bitrate"
        case `frameRate` = "frame_rate"
    }

    public struct Decoder: Codable, Equatable, Sendable {
        public var `codec`: SessionJSON.Codec
        public var `chroma444`: Bool
        public var `bit10`: Bool
        public var `width`: UInt32
        public var `height`: UInt32
        public var `hardware`: Bool
        public var `av1VisibleSize`: Bool
        public init(`codec`: SessionJSON.Codec, `chroma444`: Bool, `bit10`: Bool, `width`: UInt32, `height`: UInt32, `hardware`: Bool, `av1VisibleSize`: Bool = false) {
            self.`codec` = `codec`
            self.`chroma444` = `chroma444`
            self.`bit10` = `bit10`
            self.`width` = `width`
            self.`height` = `height`
            self.`hardware` = `hardware`
            self.`av1VisibleSize` = `av1VisibleSize`
        }
        private enum CodingKeys: String, CodingKey {
            case `codec` = "codec"
            case `chroma444` = "chroma444"
            case `bit10` = "bit10"
            case `width` = "width"
            case `height` = "height"
            case `hardware` = "hardware"
            case `av1VisibleSize` = "av1_visible_size"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `codec` = try c.decode(SessionJSON.Codec.self, forKey: .`codec`)
            `chroma444` = try c.decode(Bool.self, forKey: .`chroma444`)
            `bit10` = try c.decode(Bool.self, forKey: .`bit10`)
            `width` = try c.decode(UInt32.self, forKey: .`width`)
            `height` = try c.decode(UInt32.self, forKey: .`height`)
            `hardware` = try c.decode(Bool.self, forKey: .`hardware`)
            `av1VisibleSize` = try c.decodeIfPresent(Bool.self, forKey: .`av1VisibleSize`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`codec`, forKey: .`codec`)
            try c.encode(`chroma444`, forKey: .`chroma444`)
            try c.encode(`bit10`, forKey: .`bit10`)
            try c.encode(`width`, forKey: .`width`)
            try c.encode(`height`, forKey: .`height`)
            try c.encode(`hardware`, forKey: .`hardware`)
            if defaults || `av1VisibleSize` != false { try c.encode(`av1VisibleSize`, forKey: .`av1VisibleSize`) }
        }
    }

    public struct LocalDisplay: Codable, Equatable, Sendable {
        public var `width`: UInt32
        public var `height`: UInt32
        public var `scale`: UInt32
        public init(`width`: UInt32, `height`: UInt32, `scale`: UInt32 = 0) {
            self.`width` = `width`
            self.`height` = `height`
            self.`scale` = `scale`
        }
        private enum CodingKeys: String, CodingKey {
            case `width` = "width"
            case `height` = "height"
            case `scale` = "scale"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `width` = try c.decode(UInt32.self, forKey: .`width`)
            `height` = try c.decode(UInt32.self, forKey: .`height`)
            `scale` = try c.decodeIfPresent(UInt32.self, forKey: .`scale`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`width`, forKey: .`width`)
            try c.encode(`height`, forKey: .`height`)
            if defaults || `scale` != 0 { try c.encode(`scale`, forKey: .`scale`) }
        }
    }

    public struct StreamSettings: Codable, Equatable, Sendable {
        public var `quality`: SessionJSON.Quality
        public var `bitrateKbps`: UInt32
        public var `fps`: UInt32
        public var `chroma444`: Bool
        public var `hdr`: Bool
        public var `codec`: SessionJSON.Codec?
        public var `cursor`: Bool
        public var `weakNetwork`: SessionJSON.WeakNetwork
        public var `cinema`: Bool
        public init(`quality`: SessionJSON.Quality = SessionJSON.Quality.`auto`, `bitrateKbps`: UInt32 = 0, `fps`: UInt32 = 0, `chroma444`: Bool = false, `hdr`: Bool = false, `codec`: SessionJSON.Codec? = nil, `cursor`: Bool = false, `weakNetwork`: SessionJSON.WeakNetwork = SessionJSON.WeakNetwork.`bitrate`, `cinema`: Bool = false) {
            self.`quality` = `quality`
            self.`bitrateKbps` = `bitrateKbps`
            self.`fps` = `fps`
            self.`chroma444` = `chroma444`
            self.`hdr` = `hdr`
            self.`codec` = `codec`
            self.`cursor` = `cursor`
            self.`weakNetwork` = `weakNetwork`
            self.`cinema` = `cinema`
        }
        private enum CodingKeys: String, CodingKey {
            case `quality` = "quality"
            case `bitrateKbps` = "bitrate_kbps"
            case `fps` = "fps"
            case `chroma444` = "chroma444"
            case `hdr` = "hdr"
            case `codec` = "codec"
            case `cursor` = "cursor"
            case `weakNetwork` = "weak_network"
            case `cinema` = "cinema"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `quality` = try c.decodeIfPresent(SessionJSON.Quality.self, forKey: .`quality`) ?? SessionJSON.Quality.`auto`
            `bitrateKbps` = try c.decodeIfPresent(UInt32.self, forKey: .`bitrateKbps`) ?? 0
            `fps` = try c.decodeIfPresent(UInt32.self, forKey: .`fps`) ?? 0
            `chroma444` = try c.decodeIfPresent(Bool.self, forKey: .`chroma444`) ?? false
            `hdr` = try c.decodeIfPresent(Bool.self, forKey: .`hdr`) ?? false
            `codec` = try c.decodeIfPresent(SessionJSON.Codec.self, forKey: .`codec`)
            `cursor` = try c.decodeIfPresent(Bool.self, forKey: .`cursor`) ?? false
            `weakNetwork` = try c.decodeIfPresent(SessionJSON.WeakNetwork.self, forKey: .`weakNetwork`) ?? SessionJSON.WeakNetwork.`bitrate`
            `cinema` = try c.decodeIfPresent(Bool.self, forKey: .`cinema`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `quality` != SessionJSON.Quality.`auto` { try c.encode(`quality`, forKey: .`quality`) }
            if defaults || `bitrateKbps` != 0 { try c.encode(`bitrateKbps`, forKey: .`bitrateKbps`) }
            if defaults || `fps` != 0 { try c.encode(`fps`, forKey: .`fps`) }
            if defaults || `chroma444` != false { try c.encode(`chroma444`, forKey: .`chroma444`) }
            if defaults || `hdr` != false { try c.encode(`hdr`, forKey: .`hdr`) }
            try c.encodeIfPresent(`codec`, forKey: .`codec`)
            if defaults || `cursor` != false { try c.encode(`cursor`, forKey: .`cursor`) }
            if defaults || `weakNetwork` != SessionJSON.WeakNetwork.`bitrate` { try c.encode(`weakNetwork`, forKey: .`weakNetwork`) }
            if defaults || `cinema` != false { try c.encode(`cinema`, forKey: .`cinema`) }
        }
    }

    public struct ConnectOptions: Codable, Equatable, Sendable {
        public var `decoders`: [SessionJSON.Decoder]
        public var `display`: SessionJSON.LocalDisplay?
        public var `stream`: SessionJSON.StreamSettings?
        public var `e2eeOnly`: Bool
        public init(`decoders`: [SessionJSON.Decoder] = [], `display`: SessionJSON.LocalDisplay? = nil, `stream`: SessionJSON.StreamSettings? = nil, `e2eeOnly`: Bool = false) {
            self.`decoders` = `decoders`
            self.`display` = `display`
            self.`stream` = `stream`
            self.`e2eeOnly` = `e2eeOnly`
        }
        private enum CodingKeys: String, CodingKey {
            case `decoders` = "decoders"
            case `display` = "display"
            case `stream` = "stream"
            case `e2eeOnly` = "e2ee_only"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `decoders` = try c.decodeIfPresent([SessionJSON.Decoder].self, forKey: .`decoders`) ?? []
            `display` = try c.decodeIfPresent(SessionJSON.LocalDisplay.self, forKey: .`display`)
            `stream` = try c.decodeIfPresent(SessionJSON.StreamSettings.self, forKey: .`stream`)
            `e2eeOnly` = try c.decodeIfPresent(Bool.self, forKey: .`e2eeOnly`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `decoders` != [] { try c.encode(`decoders`, forKey: .`decoders`) }
            try c.encodeIfPresent(`display`, forKey: .`display`)
            try c.encodeIfPresent(`stream`, forKey: .`stream`)
            if defaults || `e2eeOnly` != false { try c.encode(`e2eeOnly`, forKey: .`e2eeOnly`) }
        }
    }
}
