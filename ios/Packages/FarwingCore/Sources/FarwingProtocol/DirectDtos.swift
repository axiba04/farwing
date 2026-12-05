// Ported from android/core-protocol/.../json/direct/DirectDtos.kt.
import Foundation

public enum DirectJSON {

    public struct DirectHello: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `publicKey`: String
        public var `name`: String
        public var `platform`: Platform
        public var `version`: String
        public var `proof`: String
        public var `methods`: [String]
        public var `udpPort`: Int
        public var `admits`: Bool
        public init(`deviceId`: String = "", `publicKey`: String = "", `name`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `proof`: String = "", `methods`: [String] = [], `udpPort`: Int = 0, `admits`: Bool = false) {
            self.`deviceId` = `deviceId`
            self.`publicKey` = `publicKey`
            self.`name` = `name`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`proof` = `proof`
            self.`methods` = `methods`
            self.`udpPort` = `udpPort`
            self.`admits` = `admits`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `publicKey` = "public_key"
            case `name` = "name"
            case `platform` = "platform"
            case `version` = "version"
            case `proof` = "proof"
            case `methods` = "methods"
            case `udpPort` = "udp_port"
            case `admits` = "admits"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `proof` = try c.decodeIfPresent(String.self, forKey: .`proof`) ?? ""
            `methods` = try c.decodeIfPresent([String].self, forKey: .`methods`) ?? []
            `udpPort` = try c.decodeIfPresent(Int.self, forKey: .`udpPort`) ?? 0
            `admits` = try c.decodeIfPresent(Bool.self, forKey: .`admits`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `proof` != "" { try c.encode(`proof`, forKey: .`proof`) }
            if defaults || `methods` != [] { try c.encode(`methods`, forKey: .`methods`) }
            if defaults || `udpPort` != 0 { try c.encode(`udpPort`, forKey: .`udpPort`) }
            if defaults || `admits` != false { try c.encode(`admits`, forKey: .`admits`) }
        }
    }

    public struct DirectAuth: Codable, Equatable, Sendable {
        public var `method`: String
        public init(`method`: String = "") {
            self.`method` = `method`
        }
        private enum CodingKeys: String, CodingKey {
            case `method` = "method"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `method` = try c.decodeIfPresent(String.self, forKey: .`method`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `method` != "" { try c.encode(`method`, forKey: .`method`) }
        }
    }

    public struct DirectPake: Codable, Equatable, Sendable {
        public var `kind`: String
        public var `messages`: [String]
        public var `confirm`: [String]
        public var `confirmation`: Bool
        public init(`kind`: String = "", `messages`: [String] = [], `confirm`: [String] = [], `confirmation`: Bool = false) {
            self.`kind` = `kind`
            self.`messages` = `messages`
            self.`confirm` = `confirm`
            self.`confirmation` = `confirmation`
        }
        private enum CodingKeys: String, CodingKey {
            case `kind` = "kind"
            case `messages` = "messages"
            case `confirm` = "confirm"
            case `confirmation` = "confirmation"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `kind` = try c.decodeIfPresent(String.self, forKey: .`kind`) ?? ""
            `messages` = try c.decodeIfPresent([String].self, forKey: .`messages`) ?? []
            `confirm` = try c.decodeIfPresent([String].self, forKey: .`confirm`) ?? []
            `confirmation` = try c.decodeIfPresent(Bool.self, forKey: .`confirmation`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `kind` != "" { try c.encode(`kind`, forKey: .`kind`) }
            if defaults || `messages` != [] { try c.encode(`messages`, forKey: .`messages`) }
            if defaults || `confirm` != [] { try c.encode(`confirm`, forKey: .`confirm`) }
            if defaults || `confirmation` != false { try c.encode(`confirmation`, forKey: .`confirmation`) }
        }
    }

    public struct DirectConfirm: Codable, Equatable, Sendable {
        public var `confirm`: String
        public init(`confirm`: String = "") {
            self.`confirm` = `confirm`
        }
        private enum CodingKeys: String, CodingKey {
            case `confirm` = "confirm"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `confirm` = try c.decodeIfPresent(String.self, forKey: .`confirm`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `confirm` != "" { try c.encode(`confirm`, forKey: .`confirm`) }
        }
    }

    public struct DirectAuthorized: Codable, Equatable, Sendable {
        public var `relation`: API.Relation
        public var `grants`: [String]
        public var `name`: String
        public var `platform`: Platform
        public var `version`: String
        public init(`relation`: API.Relation = API.Relation.`own`, `grants`: [String] = [], `name`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "") {
            self.`relation` = `relation`
            self.`grants` = `grants`
            self.`name` = `name`
            self.`platform` = `platform`
            self.`version` = `version`
        }
        private enum CodingKeys: String, CodingKey {
            case `relation` = "relation"
            case `grants` = "grants"
            case `name` = "name"
            case `platform` = "platform"
            case `version` = "version"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `grants` = try c.decodeIfPresent([String].self, forKey: .`grants`) ?? []
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `grants` != [] { try c.encode(`grants`, forKey: .`grants`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
        }
    }

    public struct DirectPair: Codable, Equatable, Sendable {
        public var `commit`: String
        public init(`commit`: String = "") {
            self.`commit` = `commit`
        }
        private enum CodingKeys: String, CodingKey {
            case `commit` = "commit"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `commit` = try c.decodeIfPresent(String.self, forKey: .`commit`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `commit` != "" { try c.encode(`commit`, forKey: .`commit`) }
        }
    }

    public struct DirectPairNonce: Codable, Equatable, Sendable {
        public var `nonce`: String
        public init(`nonce`: String = "") {
            self.`nonce` = `nonce`
        }
        private enum CodingKeys: String, CodingKey {
            case `nonce` = "nonce"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `nonce` = try c.decodeIfPresent(String.self, forKey: .`nonce`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `nonce` != "" { try c.encode(`nonce`, forKey: .`nonce`) }
        }
    }

    public struct DirectPaired: Codable, Equatable, Sendable {
        public var `grants`: [String]
        public var `name`: String
        public var `platform`: Platform
        public var `version`: String
        public init(`grants`: [String] = [], `name`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "") {
            self.`grants` = `grants`
            self.`name` = `name`
            self.`platform` = `platform`
            self.`version` = `version`
        }
        private enum CodingKeys: String, CodingKey {
            case `grants` = "grants"
            case `name` = "name"
            case `platform` = "platform"
            case `version` = "version"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `grants` = try c.decodeIfPresent([String].self, forKey: .`grants`) ?? []
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `grants` != [] { try c.encode(`grants`, forKey: .`grants`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
        }
    }

    public struct LanQuery: Codable, Equatable, Sendable {
        public var `t`: String
        public var `v`: UInt32
        public var `nonce`: String
        public init(`t`: String = "farwing.lan.query", `v`: UInt32 = UInt32(PROTOCOL_VERSION), `nonce`: String = "") {
            self.`t` = `t`
            self.`v` = `v`
            self.`nonce` = `nonce`
        }
        private enum CodingKeys: String, CodingKey {
            case `t` = "t"
            case `v` = "v"
            case `nonce` = "nonce"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `t` = try c.decode(String.self, forKey: .`t`)
            `v` = try c.decode(UInt32.self, forKey: .`v`)
            `nonce` = try c.decodeIfPresent(String.self, forKey: .`nonce`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`t`, forKey: .`t`)
            try c.encode(`v`, forKey: .`v`)
            if defaults || `nonce` != "" { try c.encode(`nonce`, forKey: .`nonce`) }
        }
    }

    public struct LanAnnounce: Codable, Equatable, Sendable {
        public var `t`: String
        public var `v`: UInt32
        public var `deviceId`: String
        public var `name`: String
        public var `platform`: Platform
        public var `version`: String
        public var `publicKey`: String
        public var `port`: Int
        public var `udpPort`: Int
        public var `methods`: [String]
        public var `ts`: Int64
        public var `nonce`: String
        public var `sig`: String
        public init(`t`: String = "farwing.lan.announce", `v`: UInt32 = UInt32(PROTOCOL_VERSION), `deviceId`: String = "", `name`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `publicKey`: String = "", `port`: Int = 0, `udpPort`: Int = 0, `methods`: [String] = [], `ts`: Int64 = 0, `nonce`: String = "", `sig`: String = "") {
            self.`t` = `t`
            self.`v` = `v`
            self.`deviceId` = `deviceId`
            self.`name` = `name`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`publicKey` = `publicKey`
            self.`port` = `port`
            self.`udpPort` = `udpPort`
            self.`methods` = `methods`
            self.`ts` = `ts`
            self.`nonce` = `nonce`
            self.`sig` = `sig`
        }
        private enum CodingKeys: String, CodingKey {
            case `t` = "t"
            case `v` = "v"
            case `deviceId` = "device_id"
            case `name` = "name"
            case `platform` = "platform"
            case `version` = "version"
            case `publicKey` = "public_key"
            case `port` = "port"
            case `udpPort` = "udp_port"
            case `methods` = "methods"
            case `ts` = "ts"
            case `nonce` = "nonce"
            case `sig` = "sig"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `t` = try c.decode(String.self, forKey: .`t`)
            `v` = try c.decode(UInt32.self, forKey: .`v`)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
            `port` = try c.decodeIfPresent(Int.self, forKey: .`port`) ?? 0
            `udpPort` = try c.decodeIfPresent(Int.self, forKey: .`udpPort`) ?? 0
            `methods` = try c.decodeIfPresent([String].self, forKey: .`methods`) ?? []
            `ts` = try c.decodeIfPresent(Int64.self, forKey: .`ts`) ?? 0
            `nonce` = try c.decodeIfPresent(String.self, forKey: .`nonce`) ?? ""
            `sig` = try c.decodeIfPresent(String.self, forKey: .`sig`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`t`, forKey: .`t`)
            try c.encode(`v`, forKey: .`v`)
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
            if defaults || `port` != 0 { try c.encode(`port`, forKey: .`port`) }
            if defaults || `udpPort` != 0 { try c.encode(`udpPort`, forKey: .`udpPort`) }
            if defaults || `methods` != [] { try c.encode(`methods`, forKey: .`methods`) }
            if defaults || `ts` != 0 { try c.encode(`ts`, forKey: .`ts`) }
            if defaults || `nonce` != "" { try c.encode(`nonce`, forKey: .`nonce`) }
            if defaults || `sig` != "" { try c.encode(`sig`, forKey: .`sig`) }
        }
    }
}
