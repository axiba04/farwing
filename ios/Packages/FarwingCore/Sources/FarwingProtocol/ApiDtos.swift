// Ported from android/core-protocol/.../json/api/ApiDtos.kt.
import Foundation

public enum API {
    public struct Empty: Codable, Equatable, Sendable { public init() {} }
    public enum E2ee: String, Codable, CaseIterable, Sendable {
        case `required` = "required"
        case `allowed` = "allowed"
        case `off` = "off"
    }
    public enum ForwardLayer: String, Codable, CaseIterable, Sendable {
        case `auto` = "auto"
        case `main` = "main"
        case `low` = "low"
    }
    public enum ForwardMode: String, Codable, CaseIterable, Sendable {
        case `e2ee` = "e2ee"
        case `compatible` = "compatible"
    }
    public enum Relation: String, Codable, CaseIterable, Sendable {
        case `own` = "own"
        case `friend` = "friend"
        case `assist` = "assist"
        case `trusted` = "trusted"
        case `share` = "share"
    }
    public enum Purpose: String, Codable, CaseIterable, Sendable {
        case `desktop` = "desktop"
        case `audio` = "audio"
        case `files` = "files"
        case `ports` = "ports"
        case `diagnostics` = "diagnostics"
        case `camera` = "camera"
    }
    public enum AssistMode: String, Codable, CaseIterable, Sendable {
        case `password` = "password"
        case `confirmation` = "confirmation"
        case `passwordConfirmation` = "password_confirmation"
    }
    public enum AssistRefusal: String, Codable, CaseIterable, Sendable {
        case `codeInvalid` = "code_invalid"
        case `codeRequired` = "code_required"
        case `rejected` = "rejected"
        case `unavailable` = "unavailable"
    }
    public enum PowerAction: String, Codable, CaseIterable, Sendable {
        case `wake` = "wake"
        case `reboot` = "reboot"
        case `shutdown` = "shutdown"
    }
    public enum RecordOutcome: String, Codable, CaseIterable, Sendable {
        case `open` = "open"
        case `ended` = "ended"
        case `rejected` = "rejected"
        case `codeInvalid` = "code_invalid"
        case `noAnswer` = "no_answer"
        case `busy` = "busy"
    }
    public enum FileOutcome: String, Codable, CaseIterable, Sendable {
        case `done` = "done"
        case `cancelled` = "cancelled"
        case `failed` = "failed"
        case `interrupted` = "interrupted"
    }

    public struct ServerInfo: Codable, Equatable, Sendable {
        public var `protocol`: API.ProtocolRange
        public var `server`: API.ServerIdentity
        public var `features`: API.ServerFeatures
        public var `timeMs`: Int64
        public init(`protocol`: API.ProtocolRange, `server`: API.ServerIdentity, `features`: API.ServerFeatures = API.ServerFeatures(), `timeMs`: Int64 = 0) {
            self.`protocol` = `protocol`
            self.`server` = `server`
            self.`features` = `features`
            self.`timeMs` = `timeMs`
        }
        private enum CodingKeys: String, CodingKey {
            case `protocol` = "protocol"
            case `server` = "server"
            case `features` = "features"
            case `timeMs` = "time_ms"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `protocol` = try c.decode(API.ProtocolRange.self, forKey: .`protocol`)
            `server` = try c.decode(API.ServerIdentity.self, forKey: .`server`)
            `features` = try c.decodeIfPresent(API.ServerFeatures.self, forKey: .`features`) ?? API.ServerFeatures()
            `timeMs` = try c.decodeIfPresent(Int64.self, forKey: .`timeMs`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`protocol`, forKey: .`protocol`)
            try c.encode(`server`, forKey: .`server`)
            if defaults || `features` != API.ServerFeatures() { try c.encode(`features`, forKey: .`features`) }
            if defaults || `timeMs` != 0 { try c.encode(`timeMs`, forKey: .`timeMs`) }
        }
    }

    public struct ProtocolRange: Codable, Equatable, Sendable {
        public var `name`: String
        public var `min`: UInt32
        public var `max`: UInt32
        public init(`name`: String, `min`: UInt32, `max`: UInt32) {
            self.`name` = `name`
            self.`min` = `min`
            self.`max` = `max`
        }
        private enum CodingKeys: String, CodingKey {
            case `name` = "name"
            case `min` = "min"
            case `max` = "max"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `name` = try c.decode(String.self, forKey: .`name`)
            `min` = try c.decode(UInt32.self, forKey: .`min`)
            `max` = try c.decode(UInt32.self, forKey: .`max`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`name`, forKey: .`name`)
            try c.encode(`min`, forKey: .`min`)
            try c.encode(`max`, forKey: .`max`)
        }
    }

    public struct ServerIdentity: Codable, Equatable, Sendable {
        public var `name`: String
        public var `version`: String
        public var `instanceName`: String
        public init(`name`: String, `version`: String, `instanceName`: String = "") {
            self.`name` = `name`
            self.`version` = `version`
            self.`instanceName` = `instanceName`
        }
        private enum CodingKeys: String, CodingKey {
            case `name` = "name"
            case `version` = "version"
            case `instanceName` = "instance_name"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `name` = try c.decode(String.self, forKey: .`name`)
            `version` = try c.decode(String.self, forKey: .`version`)
            `instanceName` = try c.decodeIfPresent(String.self, forKey: .`instanceName`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`name`, forKey: .`name`)
            try c.encode(`version`, forKey: .`version`)
            if defaults || `instanceName` != "" { try c.encode(`instanceName`, forKey: .`instanceName`) }
        }
    }

    public struct ServerFeatures: Codable, Equatable, Sendable {
        public var `natDiscovery`: [String]
        public var `forwarding`: API.Forwarding?
        public var `e2ee`: API.E2ee
        public init(`natDiscovery`: [String] = [], `forwarding`: API.Forwarding? = nil, `e2ee`: API.E2ee = API.E2ee.`allowed`) {
            self.`natDiscovery` = `natDiscovery`
            self.`forwarding` = `forwarding`
            self.`e2ee` = `e2ee`
        }
        private enum CodingKeys: String, CodingKey {
            case `natDiscovery` = "nat_discovery"
            case `forwarding` = "forwarding"
            case `e2ee` = "e2ee"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `natDiscovery` = try c.decodeIfPresent([String].self, forKey: .`natDiscovery`) ?? []
            `forwarding` = try c.decodeIfPresent(API.Forwarding.self, forKey: .`forwarding`)
            `e2ee` = try c.decodeIfPresent(API.E2ee.self, forKey: .`e2ee`) ?? API.E2ee.`allowed`
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `natDiscovery` != [] { try c.encode(`natDiscovery`, forKey: .`natDiscovery`) }
            try c.encodeIfPresent(`forwarding`, forKey: .`forwarding`)
            if defaults || `e2ee` != API.E2ee.`allowed` { try c.encode(`e2ee`, forKey: .`e2ee`) }
        }
    }

    public struct Forwarding: Codable, Equatable, Sendable {
        public var `threshold`: UInt32
        public var `modes`: [API.ForwardMode]
        public init(`threshold`: UInt32, `modes`: [API.ForwardMode] = []) {
            self.`threshold` = `threshold`
            self.`modes` = `modes`
        }
        private enum CodingKeys: String, CodingKey {
            case `threshold` = "threshold"
            case `modes` = "modes"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `threshold` = try c.decode(UInt32.self, forKey: .`threshold`)
            `modes` = try c.decodeIfPresent([API.ForwardMode].self, forKey: .`modes`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`threshold`, forKey: .`threshold`)
            if defaults || `modes` != [] { try c.encode(`modes`, forKey: .`modes`) }
        }
    }

    public struct LayerRequest: Codable, Equatable, Sendable {
        public var `layer`: API.ForwardLayer
        public init(`layer`: API.ForwardLayer) {
            self.`layer` = `layer`
        }
        private enum CodingKeys: String, CodingKey {
            case `layer` = "layer"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `layer` = try c.decode(API.ForwardLayer.self, forKey: .`layer`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`layer`, forKey: .`layer`)
        }
    }

    public struct DevicePolicy: Codable, Equatable, Sendable {
        public var `control`: Bool
        public var `files`: Bool
        public var `ports`: Bool
        public var `power`: Bool
        public var `wol`: Bool
        public var `assist`: Bool
        public var `maxParticipants`: UInt32
        public var `camera`: Bool
        public var `listen`: Bool
        public init(`control`: Bool = false, `files`: Bool = true, `ports`: Bool = false, `power`: Bool = false, `wol`: Bool = false, `assist`: Bool = false, `maxParticipants`: UInt32 = 8, `camera`: Bool = false, `listen`: Bool = false) {
            self.`control` = `control`
            self.`files` = `files`
            self.`ports` = `ports`
            self.`power` = `power`
            self.`wol` = `wol`
            self.`assist` = `assist`
            self.`maxParticipants` = `maxParticipants`
            self.`camera` = `camera`
            self.`listen` = `listen`
        }
        private enum CodingKeys: String, CodingKey {
            case `control` = "control"
            case `files` = "files"
            case `ports` = "ports"
            case `power` = "power"
            case `wol` = "wol"
            case `assist` = "assist"
            case `maxParticipants` = "max_participants"
            case `camera` = "camera"
            case `listen` = "listen"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `control` = try c.decodeIfPresent(Bool.self, forKey: .`control`) ?? false
            `files` = try c.decodeIfPresent(Bool.self, forKey: .`files`) ?? true
            `ports` = try c.decodeIfPresent(Bool.self, forKey: .`ports`) ?? false
            `power` = try c.decodeIfPresent(Bool.self, forKey: .`power`) ?? false
            `wol` = try c.decodeIfPresent(Bool.self, forKey: .`wol`) ?? false
            `assist` = try c.decodeIfPresent(Bool.self, forKey: .`assist`) ?? false
            `maxParticipants` = try c.decodeIfPresent(UInt32.self, forKey: .`maxParticipants`) ?? 8
            `camera` = try c.decodeIfPresent(Bool.self, forKey: .`camera`) ?? false
            `listen` = try c.decodeIfPresent(Bool.self, forKey: .`listen`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `control` != false { try c.encode(`control`, forKey: .`control`) }
            if defaults || `files` != true { try c.encode(`files`, forKey: .`files`) }
            if defaults || `ports` != false { try c.encode(`ports`, forKey: .`ports`) }
            if defaults || `power` != false { try c.encode(`power`, forKey: .`power`) }
            if defaults || `wol` != false { try c.encode(`wol`, forKey: .`wol`) }
            if defaults || `assist` != false { try c.encode(`assist`, forKey: .`assist`) }
            if defaults || `maxParticipants` != 8 { try c.encode(`maxParticipants`, forKey: .`maxParticipants`) }
            if defaults || `camera` != false { try c.encode(`camera`, forKey: .`camera`) }
            if defaults || `listen` != false { try c.encode(`listen`, forKey: .`listen`) }
        }
    }

    public struct HardwareInfo: Codable, Equatable, Sendable {
        public var `cpu`: String
        public var `baseBoard`: String
        public var `video`: [String]
        public var `memory`: Int64
        public var `screen`: String
        public var `mac`: String
        public init(`cpu`: String = "", `baseBoard`: String = "", `video`: [String] = [], `memory`: Int64 = 0, `screen`: String = "", `mac`: String = "") {
            self.`cpu` = `cpu`
            self.`baseBoard` = `baseBoard`
            self.`video` = `video`
            self.`memory` = `memory`
            self.`screen` = `screen`
            self.`mac` = `mac`
        }
        private enum CodingKeys: String, CodingKey {
            case `cpu` = "cpu"
            case `baseBoard` = "base_board"
            case `video` = "video"
            case `memory` = "memory"
            case `screen` = "screen"
            case `mac` = "mac"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `cpu` = try c.decodeIfPresent(String.self, forKey: .`cpu`) ?? ""
            `baseBoard` = try c.decodeIfPresent(String.self, forKey: .`baseBoard`) ?? ""
            `video` = try c.decodeIfPresent([String].self, forKey: .`video`) ?? []
            `memory` = try c.decodeIfPresent(Int64.self, forKey: .`memory`) ?? 0
            `screen` = try c.decodeIfPresent(String.self, forKey: .`screen`) ?? ""
            `mac` = try c.decodeIfPresent(String.self, forKey: .`mac`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `cpu` != "" { try c.encode(`cpu`, forKey: .`cpu`) }
            if defaults || `baseBoard` != "" { try c.encode(`baseBoard`, forKey: .`baseBoard`) }
            if defaults || `video` != [] { try c.encode(`video`, forKey: .`video`) }
            if defaults || `memory` != 0 { try c.encode(`memory`, forKey: .`memory`) }
            if defaults || `screen` != "" { try c.encode(`screen`, forKey: .`screen`) }
            if defaults || `mac` != "" { try c.encode(`mac`, forKey: .`mac`) }
        }
    }

    public struct DeviceInitRequest: Codable, Equatable, Sendable {
        public var `installationId`: String
        public var `name`: String
        public var `platform`: Platform
        public var `os`: String
        public var `version`: String
        public var `publicKey`: String
        public var `timestamp`: Int64
        public var `proof`: String
        public var `capabilities`: [String]
        public var `policy`: API.DevicePolicy
        public var `hardware`: API.HardwareInfo?
        public init(`installationId`: String = "", `name`: String = "", `platform`: Platform = Platform.`windows`, `os`: String = "", `version`: String = "", `publicKey`: String = "", `timestamp`: Int64 = 0, `proof`: String = "", `capabilities`: [String] = [], `policy`: API.DevicePolicy = API.DevicePolicy(), `hardware`: API.HardwareInfo? = nil) {
            self.`installationId` = `installationId`
            self.`name` = `name`
            self.`platform` = `platform`
            self.`os` = `os`
            self.`version` = `version`
            self.`publicKey` = `publicKey`
            self.`timestamp` = `timestamp`
            self.`proof` = `proof`
            self.`capabilities` = `capabilities`
            self.`policy` = `policy`
            self.`hardware` = `hardware`
        }
        private enum CodingKeys: String, CodingKey {
            case `installationId` = "installation_id"
            case `name` = "name"
            case `platform` = "platform"
            case `os` = "os"
            case `version` = "version"
            case `publicKey` = "public_key"
            case `timestamp` = "timestamp"
            case `proof` = "proof"
            case `capabilities` = "capabilities"
            case `policy` = "policy"
            case `hardware` = "hardware"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `installationId` = try c.decodeIfPresent(String.self, forKey: .`installationId`) ?? ""
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `os` = try c.decodeIfPresent(String.self, forKey: .`os`) ?? ""
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
            `timestamp` = try c.decodeIfPresent(Int64.self, forKey: .`timestamp`) ?? 0
            `proof` = try c.decodeIfPresent(String.self, forKey: .`proof`) ?? ""
            `capabilities` = try c.decodeIfPresent([String].self, forKey: .`capabilities`) ?? []
            `policy` = try c.decodeIfPresent(API.DevicePolicy.self, forKey: .`policy`) ?? API.DevicePolicy()
            `hardware` = try c.decodeIfPresent(API.HardwareInfo.self, forKey: .`hardware`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `installationId` != "" { try c.encode(`installationId`, forKey: .`installationId`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `os` != "" { try c.encode(`os`, forKey: .`os`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
            if defaults || `timestamp` != 0 { try c.encode(`timestamp`, forKey: .`timestamp`) }
            if defaults || `proof` != "" { try c.encode(`proof`, forKey: .`proof`) }
            if defaults || `capabilities` != [] { try c.encode(`capabilities`, forKey: .`capabilities`) }
            if defaults || `policy` != API.DevicePolicy() { try c.encode(`policy`, forKey: .`policy`) }
            try c.encodeIfPresent(`hardware`, forKey: .`hardware`)
        }
    }

    public struct DeviceInitResponse: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public init(`deviceId`: String, `alias`: String = "") {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decode(String.self, forKey: .`deviceId`)
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`deviceId`, forKey: .`deviceId`)
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
        }
    }

    public struct Participant: Codable, Equatable, Sendable {
        public var `participantId`: String
        public var `sessionId`: String
        public var `userId`: String
        public var `nickname`: String
        public var `deviceId`: String
        public var `deviceAlias`: String
        public var `relation`: API.Relation
        public var `purpose`: String
        public var `startedAt`: Int64
        public init(`participantId`: String = "", `sessionId`: String = "", `userId`: String = "", `nickname`: String = "", `deviceId`: String = "", `deviceAlias`: String = "", `relation`: API.Relation = API.Relation.`own`, `purpose`: String = "", `startedAt`: Int64 = 0) {
            self.`participantId` = `participantId`
            self.`sessionId` = `sessionId`
            self.`userId` = `userId`
            self.`nickname` = `nickname`
            self.`deviceId` = `deviceId`
            self.`deviceAlias` = `deviceAlias`
            self.`relation` = `relation`
            self.`purpose` = `purpose`
            self.`startedAt` = `startedAt`
        }
        private enum CodingKeys: String, CodingKey {
            case `participantId` = "participant_id"
            case `sessionId` = "session_id"
            case `userId` = "user_id"
            case `nickname` = "nickname"
            case `deviceId` = "device_id"
            case `deviceAlias` = "device_alias"
            case `relation` = "relation"
            case `purpose` = "purpose"
            case `startedAt` = "started_at"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `participantId` = try c.decodeIfPresent(String.self, forKey: .`participantId`) ?? ""
            `sessionId` = try c.decodeIfPresent(String.self, forKey: .`sessionId`) ?? ""
            `userId` = try c.decodeIfPresent(String.self, forKey: .`userId`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `deviceAlias` = try c.decodeIfPresent(String.self, forKey: .`deviceAlias`) ?? ""
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `purpose` = try c.decodeIfPresent(String.self, forKey: .`purpose`) ?? ""
            `startedAt` = try c.decodeIfPresent(Int64.self, forKey: .`startedAt`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `participantId` != "" { try c.encode(`participantId`, forKey: .`participantId`) }
            if defaults || `sessionId` != "" { try c.encode(`sessionId`, forKey: .`sessionId`) }
            if defaults || `userId` != "" { try c.encode(`userId`, forKey: .`userId`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `deviceAlias` != "" { try c.encode(`deviceAlias`, forKey: .`deviceAlias`) }
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `purpose` != "" { try c.encode(`purpose`, forKey: .`purpose`) }
            if defaults || `startedAt` != 0 { try c.encode(`startedAt`, forKey: .`startedAt`) }
        }
    }

    public struct UserSummary: Codable, Equatable, Sendable {
        public var `userId`: String
        public var `username`: String
        public var `nickname`: String
        public init(`userId`: String = "", `username`: String = "", `nickname`: String = "") {
            self.`userId` = `userId`
            self.`username` = `username`
            self.`nickname` = `nickname`
        }
        private enum CodingKeys: String, CodingKey {
            case `userId` = "user_id"
            case `username` = "username"
            case `nickname` = "nickname"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `userId` = try c.decodeIfPresent(String.self, forKey: .`userId`) ?? ""
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `userId` != "" { try c.encode(`userId`, forKey: .`userId`) }
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
        }
    }

    public struct Device: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public var `status`: String
        public var `platform`: Platform
        public var `version`: String
        public var `capabilities`: [String]
        public var `policy`: API.DevicePolicy
        public var `wolSupported`: Bool
        public var `wallpaperUrl`: String
        public var `participants`: [API.Participant]
        public var `lastSeenAt`: Int64
        public var `owner`: API.UserSummary?
        public var `granted`: [String]
        public var `publicKey`: String
        public init(`deviceId`: String = "", `alias`: String = "", `status`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `capabilities`: [String] = [], `policy`: API.DevicePolicy = API.DevicePolicy(), `wolSupported`: Bool = false, `wallpaperUrl`: String = "", `participants`: [API.Participant] = [], `lastSeenAt`: Int64 = 0, `owner`: API.UserSummary? = nil, `granted`: [String] = [], `publicKey`: String = "") {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
            self.`status` = `status`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`capabilities` = `capabilities`
            self.`policy` = `policy`
            self.`wolSupported` = `wolSupported`
            self.`wallpaperUrl` = `wallpaperUrl`
            self.`participants` = `participants`
            self.`lastSeenAt` = `lastSeenAt`
            self.`owner` = `owner`
            self.`granted` = `granted`
            self.`publicKey` = `publicKey`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
            case `status` = "status"
            case `platform` = "platform"
            case `version` = "version"
            case `capabilities` = "capabilities"
            case `policy` = "policy"
            case `wolSupported` = "wol_supported"
            case `wallpaperUrl` = "wallpaper_url"
            case `participants` = "participants"
            case `lastSeenAt` = "last_seen_at"
            case `owner` = "owner"
            case `granted` = "granted"
            case `publicKey` = "public_key"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `status` = try c.decodeIfPresent(String.self, forKey: .`status`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `capabilities` = try c.decodeIfPresent([String].self, forKey: .`capabilities`) ?? []
            `policy` = try c.decodeIfPresent(API.DevicePolicy.self, forKey: .`policy`) ?? API.DevicePolicy()
            `wolSupported` = try c.decodeIfPresent(Bool.self, forKey: .`wolSupported`) ?? false
            `wallpaperUrl` = try c.decodeIfPresent(String.self, forKey: .`wallpaperUrl`) ?? ""
            `participants` = try c.decodeIfPresent([API.Participant].self, forKey: .`participants`) ?? []
            `lastSeenAt` = try c.decodeIfPresent(Int64.self, forKey: .`lastSeenAt`) ?? 0
            `owner` = try c.decodeIfPresent(API.UserSummary.self, forKey: .`owner`)
            `granted` = try c.decodeIfPresent([String].self, forKey: .`granted`) ?? []
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `status` != "" { try c.encode(`status`, forKey: .`status`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `capabilities` != [] { try c.encode(`capabilities`, forKey: .`capabilities`) }
            if defaults || `policy` != API.DevicePolicy() { try c.encode(`policy`, forKey: .`policy`) }
            if defaults || `wolSupported` != false { try c.encode(`wolSupported`, forKey: .`wolSupported`) }
            if defaults || `wallpaperUrl` != "" { try c.encode(`wallpaperUrl`, forKey: .`wallpaperUrl`) }
            if defaults || `participants` != [] { try c.encode(`participants`, forKey: .`participants`) }
            if defaults || `lastSeenAt` != 0 { try c.encode(`lastSeenAt`, forKey: .`lastSeenAt`) }
            try c.encodeIfPresent(`owner`, forKey: .`owner`)
            if defaults || `granted` != [] { try c.encode(`granted`, forKey: .`granted`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
        }
    }

    public struct DeviceList: Codable, Equatable, Sendable {
        public var `currentDevice`: API.Device
        public var `own`: [API.Device]
        public var `shared`: [API.Device]
        public init(`currentDevice`: API.Device, `own`: [API.Device] = [], `shared`: [API.Device] = []) {
            self.`currentDevice` = `currentDevice`
            self.`own` = `own`
            self.`shared` = `shared`
        }
        private enum CodingKeys: String, CodingKey {
            case `currentDevice` = "current_device"
            case `own` = "own"
            case `shared` = "shared"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `currentDevice` = try c.decode(API.Device.self, forKey: .`currentDevice`)
            `own` = try c.decodeIfPresent([API.Device].self, forKey: .`own`) ?? []
            `shared` = try c.decodeIfPresent([API.Device].self, forKey: .`shared`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`currentDevice`, forKey: .`currentDevice`)
            if defaults || `own` != [] { try c.encode(`own`, forKey: .`own`) }
            if defaults || `shared` != [] { try c.encode(`shared`, forKey: .`shared`) }
        }
    }

    public struct DeviceDetail: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public var `platform`: Platform
        public var `os`: String
        public var `version`: String
        public var `online`: Bool
        public var `registeredAt`: Int64
        public var `lastSeenAt`: Int64
        public var `connectId`: String?
        public var `hardware`: API.HardwareInfo?
        public var `owner`: API.UserSummary?
        public init(`deviceId`: String = "", `alias`: String = "", `platform`: Platform = Platform.`windows`, `os`: String = "", `version`: String = "", `online`: Bool = false, `registeredAt`: Int64 = 0, `lastSeenAt`: Int64 = 0, `connectId`: String? = nil, `hardware`: API.HardwareInfo? = nil, `owner`: API.UserSummary? = nil) {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
            self.`platform` = `platform`
            self.`os` = `os`
            self.`version` = `version`
            self.`online` = `online`
            self.`registeredAt` = `registeredAt`
            self.`lastSeenAt` = `lastSeenAt`
            self.`connectId` = `connectId`
            self.`hardware` = `hardware`
            self.`owner` = `owner`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
            case `platform` = "platform"
            case `os` = "os"
            case `version` = "version"
            case `online` = "online"
            case `registeredAt` = "registered_at"
            case `lastSeenAt` = "last_seen_at"
            case `connectId` = "connect_id"
            case `hardware` = "hardware"
            case `owner` = "owner"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `os` = try c.decodeIfPresent(String.self, forKey: .`os`) ?? ""
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `online` = try c.decodeIfPresent(Bool.self, forKey: .`online`) ?? false
            `registeredAt` = try c.decodeIfPresent(Int64.self, forKey: .`registeredAt`) ?? 0
            `lastSeenAt` = try c.decodeIfPresent(Int64.self, forKey: .`lastSeenAt`) ?? 0
            `connectId` = try c.decodeIfPresent(String.self, forKey: .`connectId`)
            `hardware` = try c.decodeIfPresent(API.HardwareInfo.self, forKey: .`hardware`)
            `owner` = try c.decodeIfPresent(API.UserSummary.self, forKey: .`owner`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `os` != "" { try c.encode(`os`, forKey: .`os`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `online` != false { try c.encode(`online`, forKey: .`online`) }
            if defaults || `registeredAt` != 0 { try c.encode(`registeredAt`, forKey: .`registeredAt`) }
            if defaults || `lastSeenAt` != 0 { try c.encode(`lastSeenAt`, forKey: .`lastSeenAt`) }
            try c.encodeIfPresent(`connectId`, forKey: .`connectId`)
            try c.encodeIfPresent(`hardware`, forKey: .`hardware`)
            try c.encodeIfPresent(`owner`, forKey: .`owner`)
        }
    }

    public struct RenameRequest: Codable, Equatable, Sendable {
        public var `alias`: String
        public init(`alias`: String) {
            self.`alias` = `alias`
        }
        private enum CodingKeys: String, CodingKey {
            case `alias` = "alias"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `alias` = try c.decode(String.self, forKey: .`alias`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`alias`, forKey: .`alias`)
        }
    }

    public struct RenameResponse: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public init(`deviceId`: String, `alias`: String) {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decode(String.self, forKey: .`deviceId`)
            `alias` = try c.decode(String.self, forKey: .`alias`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`deviceId`, forKey: .`deviceId`)
            try c.encode(`alias`, forKey: .`alias`)
        }
    }

    public struct WallpaperResponse: Codable, Equatable, Sendable {
        public var `wallpaperUrl`: String
        public init(`wallpaperUrl`: String) {
            self.`wallpaperUrl` = `wallpaperUrl`
        }
        private enum CodingKeys: String, CodingKey {
            case `wallpaperUrl` = "wallpaper_url"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `wallpaperUrl` = try c.decode(String.self, forKey: .`wallpaperUrl`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`wallpaperUrl`, forKey: .`wallpaperUrl`)
        }
    }

    public struct WolInfoRequest: Codable, Equatable, Sendable {
        public var `mac`: String
        public var `innerIp`: String
        public var `subnetMask`: String
        public init(`mac`: String, `innerIp`: String, `subnetMask`: String) {
            self.`mac` = `mac`
            self.`innerIp` = `innerIp`
            self.`subnetMask` = `subnetMask`
        }
        private enum CodingKeys: String, CodingKey {
            case `mac` = "mac"
            case `innerIp` = "inner_ip"
            case `subnetMask` = "subnet_mask"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `mac` = try c.decode(String.self, forKey: .`mac`)
            `innerIp` = try c.decode(String.self, forKey: .`innerIp`)
            `subnetMask` = try c.decode(String.self, forKey: .`subnetMask`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`mac`, forKey: .`mac`)
            try c.encode(`innerIp`, forKey: .`innerIp`)
            try c.encode(`subnetMask`, forKey: .`subnetMask`)
        }
    }

    public struct WolInfoResponse: Codable, Equatable, Sendable {
        public var `supported`: Bool
        public init(`supported`: Bool) {
            self.`supported` = `supported`
        }
        private enum CodingKeys: String, CodingKey {
            case `supported` = "supported"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `supported` = try c.decode(Bool.self, forKey: .`supported`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`supported`, forKey: .`supported`)
        }
    }

    public struct LoginRequest: Codable, Equatable, Sendable {
        public var `username`: String
        public var `password`: String
        public init(`username`: String, `password`: String) {
            self.`username` = `username`
            self.`password` = `password`
        }
        private enum CodingKeys: String, CodingKey {
            case `username` = "username"
            case `password` = "password"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `username` = try c.decode(String.self, forKey: .`username`)
            `password` = try c.decode(String.self, forKey: .`password`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`username`, forKey: .`username`)
            try c.encode(`password`, forKey: .`password`)
        }
    }

    public struct LoginResponse: Codable, Equatable, Sendable {
        public var `accessToken`: String
        public var `userId`: String
        public var `username`: String
        public var `nickname`: String
        public init(`accessToken`: String, `userId`: String, `username`: String = "", `nickname`: String = "") {
            self.`accessToken` = `accessToken`
            self.`userId` = `userId`
            self.`username` = `username`
            self.`nickname` = `nickname`
        }
        private enum CodingKeys: String, CodingKey {
            case `accessToken` = "access_token"
            case `userId` = "user_id"
            case `username` = "username"
            case `nickname` = "nickname"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `accessToken` = try c.decode(String.self, forKey: .`accessToken`)
            `userId` = try c.decode(String.self, forKey: .`userId`)
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`accessToken`, forKey: .`accessToken`)
            try c.encode(`userId`, forKey: .`userId`)
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
        }
    }

    public struct Me: Codable, Equatable, Sendable {
        public var `userId`: String
        public var `username`: String
        public var `nickname`: String
        public init(`userId`: String, `username`: String = "", `nickname`: String = "") {
            self.`userId` = `userId`
            self.`username` = `username`
            self.`nickname` = `nickname`
        }
        private enum CodingKeys: String, CodingKey {
            case `userId` = "user_id"
            case `username` = "username"
            case `nickname` = "nickname"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `userId` = try c.decode(String.self, forKey: .`userId`)
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`userId`, forKey: .`userId`)
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
        }
    }

    public struct AuthSession: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `deviceAlias`: String
        public var `platform`: Platform
        public var `createdAt`: Int64
        public var `lastUsedAt`: Int64
        public var `current`: Bool
        public init(`deviceId`: String = "", `deviceAlias`: String = "", `platform`: Platform = Platform.`windows`, `createdAt`: Int64 = 0, `lastUsedAt`: Int64 = 0, `current`: Bool = false) {
            self.`deviceId` = `deviceId`
            self.`deviceAlias` = `deviceAlias`
            self.`platform` = `platform`
            self.`createdAt` = `createdAt`
            self.`lastUsedAt` = `lastUsedAt`
            self.`current` = `current`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `deviceAlias` = "device_alias"
            case `platform` = "platform"
            case `createdAt` = "created_at"
            case `lastUsedAt` = "last_used_at"
            case `current` = "current"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `deviceAlias` = try c.decodeIfPresent(String.self, forKey: .`deviceAlias`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `createdAt` = try c.decodeIfPresent(Int64.self, forKey: .`createdAt`) ?? 0
            `lastUsedAt` = try c.decodeIfPresent(Int64.self, forKey: .`lastUsedAt`) ?? 0
            `current` = try c.decodeIfPresent(Bool.self, forKey: .`current`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `deviceAlias` != "" { try c.encode(`deviceAlias`, forKey: .`deviceAlias`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `createdAt` != 0 { try c.encode(`createdAt`, forKey: .`createdAt`) }
            if defaults || `lastUsedAt` != 0 { try c.encode(`lastUsedAt`, forKey: .`lastUsedAt`) }
            if defaults || `current` != false { try c.encode(`current`, forKey: .`current`) }
        }
    }

    public struct AuthSessions: Codable, Equatable, Sendable {
        public var `sessions`: [API.AuthSession]
        public init(`sessions`: [API.AuthSession] = []) {
            self.`sessions` = `sessions`
        }
        private enum CodingKeys: String, CodingKey {
            case `sessions` = "sessions"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `sessions` = try c.decodeIfPresent([API.AuthSession].self, forKey: .`sessions`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `sessions` != [] { try c.encode(`sessions`, forKey: .`sessions`) }
        }
    }

    public struct GuestSession: Codable, Equatable, Sendable {
        public var `guestToken`: String
        public var `expiresAt`: Int64
        public init(`guestToken`: String, `expiresAt`: Int64) {
            self.`guestToken` = `guestToken`
            self.`expiresAt` = `expiresAt`
        }
        private enum CodingKeys: String, CodingKey {
            case `guestToken` = "guest_token"
            case `expiresAt` = "expires_at"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `guestToken` = try c.decode(String.self, forKey: .`guestToken`)
            `expiresAt` = try c.decode(Int64.self, forKey: .`expiresAt`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`guestToken`, forKey: .`guestToken`)
            try c.encode(`expiresAt`, forKey: .`expiresAt`)
        }
    }

    public struct Friend: Codable, Equatable, Sendable {
        public var `user`: API.UserSummary
        public var `since`: Int64
        public init(`user`: API.UserSummary = API.UserSummary(), `since`: Int64 = 0) {
            self.`user` = `user`
            self.`since` = `since`
        }
        private enum CodingKeys: String, CodingKey {
            case `user` = "user"
            case `since` = "since"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `user` = try c.decodeIfPresent(API.UserSummary.self, forKey: .`user`) ?? API.UserSummary()
            `since` = try c.decodeIfPresent(Int64.self, forKey: .`since`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `user` != API.UserSummary() { try c.encode(`user`, forKey: .`user`) }
            if defaults || `since` != 0 { try c.encode(`since`, forKey: .`since`) }
        }
    }

    public struct FriendList: Codable, Equatable, Sendable {
        public var `friends`: [API.Friend]
        public init(`friends`: [API.Friend] = []) {
            self.`friends` = `friends`
        }
        private enum CodingKeys: String, CodingKey {
            case `friends` = "friends"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `friends` = try c.decodeIfPresent([API.Friend].self, forKey: .`friends`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `friends` != [] { try c.encode(`friends`, forKey: .`friends`) }
        }
    }

    public struct FriendRequestCreate: Codable, Equatable, Sendable {
        public var `username`: String
        public init(`username`: String) {
            self.`username` = `username`
        }
        private enum CodingKeys: String, CodingKey {
            case `username` = "username"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `username` = try c.decode(String.self, forKey: .`username`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`username`, forKey: .`username`)
        }
    }

    public struct FriendAccept: Codable, Equatable, Sendable {
        public var `caps`: [String]
        public init(`caps`: [String]) {
            self.`caps` = `caps`
        }
        private enum CodingKeys: String, CodingKey {
            case `caps` = "caps"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `caps` = try c.decode([String].self, forKey: .`caps`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`caps`, forKey: .`caps`)
        }
    }

    public struct FriendRequest: Codable, Equatable, Sendable {
        public var `id`: String
        public var `user`: API.UserSummary
        public var `createdAt`: Int64
        public init(`id`: String = "", `user`: API.UserSummary = API.UserSummary(), `createdAt`: Int64 = 0) {
            self.`id` = `id`
            self.`user` = `user`
            self.`createdAt` = `createdAt`
        }
        private enum CodingKeys: String, CodingKey {
            case `id` = "id"
            case `user` = "user"
            case `createdAt` = "created_at"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `id` = try c.decodeIfPresent(String.self, forKey: .`id`) ?? ""
            `user` = try c.decodeIfPresent(API.UserSummary.self, forKey: .`user`) ?? API.UserSummary()
            `createdAt` = try c.decodeIfPresent(Int64.self, forKey: .`createdAt`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `id` != "" { try c.encode(`id`, forKey: .`id`) }
            if defaults || `user` != API.UserSummary() { try c.encode(`user`, forKey: .`user`) }
            if defaults || `createdAt` != 0 { try c.encode(`createdAt`, forKey: .`createdAt`) }
        }
    }

    public struct FriendRequests: Codable, Equatable, Sendable {
        public var `incoming`: [API.FriendRequest]
        public var `outgoing`: [API.FriendRequest]
        public init(`incoming`: [API.FriendRequest] = [], `outgoing`: [API.FriendRequest] = []) {
            self.`incoming` = `incoming`
            self.`outgoing` = `outgoing`
        }
        private enum CodingKeys: String, CodingKey {
            case `incoming` = "incoming"
            case `outgoing` = "outgoing"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `incoming` = try c.decodeIfPresent([API.FriendRequest].self, forKey: .`incoming`) ?? []
            `outgoing` = try c.decodeIfPresent([API.FriendRequest].self, forKey: .`outgoing`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `incoming` != [] { try c.encode(`incoming`, forKey: .`incoming`) }
            if defaults || `outgoing` != [] { try c.encode(`outgoing`, forKey: .`outgoing`) }
        }
    }

    public struct Grants: Codable, Equatable, Sendable {
        public var `default`: [String]
        public var `devices`: [String: [String]]
        public init(`default`: [String] = [], `devices`: [String: [String]] = [:]) {
            self.`default` = `default`
            self.`devices` = `devices`
        }
        private enum CodingKeys: String, CodingKey {
            case `default` = "default"
            case `devices` = "devices"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `default` = try c.decodeIfPresent([String].self, forKey: .`default`) ?? []
            `devices` = try c.decodeIfPresent([String: [String]].self, forKey: .`devices`) ?? [:]
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `default` != [] { try c.encode(`default`, forKey: .`default`) }
            if defaults || `devices` != [:] { try c.encode(`devices`, forKey: .`devices`) }
        }
    }

    public struct UpdateInfo: Codable, Equatable, Sendable {
        public var `latest`: API.ReleaseInfo?
        public init(`latest`: API.ReleaseInfo? = nil) {
            self.`latest` = `latest`
        }
        private enum CodingKeys: String, CodingKey {
            case `latest` = "latest"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `latest` = try c.decodeIfPresent(API.ReleaseInfo.self, forKey: .`latest`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encodeIfPresent(`latest`, forKey: .`latest`)
        }
    }

    public struct ReleaseInfo: Codable, Equatable, Sendable {
        public var `version`: String
        public var `prerelease`: Bool
        public var `publishedAt`: Int64
        public var `notes`: String
        public var `url`: String
        public init(`version`: String = "", `prerelease`: Bool = false, `publishedAt`: Int64 = 0, `notes`: String = "", `url`: String = "") {
            self.`version` = `version`
            self.`prerelease` = `prerelease`
            self.`publishedAt` = `publishedAt`
            self.`notes` = `notes`
            self.`url` = `url`
        }
        private enum CodingKeys: String, CodingKey {
            case `version` = "version"
            case `prerelease` = "prerelease"
            case `publishedAt` = "published_at"
            case `notes` = "notes"
            case `url` = "url"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `prerelease` = try c.decodeIfPresent(Bool.self, forKey: .`prerelease`) ?? false
            `publishedAt` = try c.decodeIfPresent(Int64.self, forKey: .`publishedAt`) ?? 0
            `notes` = try c.decodeIfPresent(String.self, forKey: .`notes`) ?? ""
            `url` = try c.decodeIfPresent(String.self, forKey: .`url`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `prerelease` != false { try c.encode(`prerelease`, forKey: .`prerelease`) }
            if defaults || `publishedAt` != 0 { try c.encode(`publishedAt`, forKey: .`publishedAt`) }
            if defaults || `notes` != "" { try c.encode(`notes`, forKey: .`notes`) }
            if defaults || `url` != "" { try c.encode(`url`, forKey: .`url`) }
        }
    }

    public struct PresenceTicket: Codable, Equatable, Sendable {
        public var `ticket`: String
        public var `endpoints`: [String]
        public var `connectTimeoutMs`: UInt32
        public var `retryDelayMs`: UInt32
        public var `maxReconnectDelayS`: UInt32
        public init(`ticket`: String, `endpoints`: [String], `connectTimeoutMs`: UInt32, `retryDelayMs`: UInt32, `maxReconnectDelayS`: UInt32) {
            self.`ticket` = `ticket`
            self.`endpoints` = `endpoints`
            self.`connectTimeoutMs` = `connectTimeoutMs`
            self.`retryDelayMs` = `retryDelayMs`
            self.`maxReconnectDelayS` = `maxReconnectDelayS`
        }
        private enum CodingKeys: String, CodingKey {
            case `ticket` = "ticket"
            case `endpoints` = "endpoints"
            case `connectTimeoutMs` = "connect_timeout_ms"
            case `retryDelayMs` = "retry_delay_ms"
            case `maxReconnectDelayS` = "max_reconnect_delay_s"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `ticket` = try c.decode(String.self, forKey: .`ticket`)
            `endpoints` = try c.decode([String].self, forKey: .`endpoints`)
            `connectTimeoutMs` = try c.decode(UInt32.self, forKey: .`connectTimeoutMs`)
            `retryDelayMs` = try c.decode(UInt32.self, forKey: .`retryDelayMs`)
            `maxReconnectDelayS` = try c.decode(UInt32.self, forKey: .`maxReconnectDelayS`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`ticket`, forKey: .`ticket`)
            try c.encode(`endpoints`, forKey: .`endpoints`)
            try c.encode(`connectTimeoutMs`, forKey: .`connectTimeoutMs`)
            try c.encode(`retryDelayMs`, forKey: .`retryDelayMs`)
            try c.encode(`maxReconnectDelayS`, forKey: .`maxReconnectDelayS`)
        }
    }

    public struct CreateSessionRequest: Codable, Equatable, Sendable {
        public var `targetDeviceId`: String
        public var `purpose`: API.Purpose
        public var `presence`: Bool
        public var `visit`: String
        public init(`targetDeviceId`: String, `purpose`: API.Purpose, `presence`: Bool = false, `visit`: String = "") {
            self.`targetDeviceId` = `targetDeviceId`
            self.`purpose` = `purpose`
            self.`presence` = `presence`
            self.`visit` = `visit`
        }
        private enum CodingKeys: String, CodingKey {
            case `targetDeviceId` = "target_device_id"
            case `purpose` = "purpose"
            case `presence` = "presence"
            case `visit` = "visit"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `targetDeviceId` = try c.decode(String.self, forKey: .`targetDeviceId`)
            `purpose` = try c.decode(API.Purpose.self, forKey: .`purpose`)
            `presence` = try c.decodeIfPresent(Bool.self, forKey: .`presence`) ?? false
            `visit` = try c.decodeIfPresent(String.self, forKey: .`visit`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`targetDeviceId`, forKey: .`targetDeviceId`)
            try c.encode(`purpose`, forKey: .`purpose`)
            if defaults || `presence` != false { try c.encode(`presence`, forKey: .`presence`) }
            if defaults || `visit` != "" { try c.encode(`visit`, forKey: .`visit`) }
        }
    }

    public struct SessionTarget: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public var `platform`: Platform
        public var `version`: String
        public var `capabilities`: [String]
        public var `relation`: API.Relation
        public var `granted`: [String]
        public var `publicKey`: String
        public init(`deviceId`: String = "", `alias`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `capabilities`: [String] = [], `relation`: API.Relation = API.Relation.`own`, `granted`: [String] = [], `publicKey`: String = "") {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`capabilities` = `capabilities`
            self.`relation` = `relation`
            self.`granted` = `granted`
            self.`publicKey` = `publicKey`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
            case `platform` = "platform"
            case `version` = "version"
            case `capabilities` = "capabilities"
            case `relation` = "relation"
            case `granted` = "granted"
            case `publicKey` = "public_key"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `capabilities` = try c.decodeIfPresent([String].self, forKey: .`capabilities`) ?? []
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `granted` = try c.decodeIfPresent([String].self, forKey: .`granted`) ?? []
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `capabilities` != [] { try c.encode(`capabilities`, forKey: .`capabilities`) }
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `granted` != [] { try c.encode(`granted`, forKey: .`granted`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
        }
    }

    public struct SessionTicket: Codable, Equatable, Sendable {
        public var `sessionId`: String
        public var `ticket`: String
        public var `endpoints`: [String]
        public var `connectTimeoutMs`: UInt32
        public var `retryDelayMs`: UInt32
        public var `target`: API.SessionTarget
        public init(`sessionId`: String, `ticket`: String = "", `endpoints`: [String], `connectTimeoutMs`: UInt32, `retryDelayMs`: UInt32, `target`: API.SessionTarget = API.SessionTarget()) {
            self.`sessionId` = `sessionId`
            self.`ticket` = `ticket`
            self.`endpoints` = `endpoints`
            self.`connectTimeoutMs` = `connectTimeoutMs`
            self.`retryDelayMs` = `retryDelayMs`
            self.`target` = `target`
        }
        private enum CodingKeys: String, CodingKey {
            case `sessionId` = "session_id"
            case `ticket` = "ticket"
            case `endpoints` = "endpoints"
            case `connectTimeoutMs` = "connect_timeout_ms"
            case `retryDelayMs` = "retry_delay_ms"
            case `target` = "target"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `sessionId` = try c.decode(String.self, forKey: .`sessionId`)
            `ticket` = try c.decodeIfPresent(String.self, forKey: .`ticket`) ?? ""
            `endpoints` = try c.decode([String].self, forKey: .`endpoints`)
            `connectTimeoutMs` = try c.decode(UInt32.self, forKey: .`connectTimeoutMs`)
            `retryDelayMs` = try c.decode(UInt32.self, forKey: .`retryDelayMs`)
            `target` = try c.decodeIfPresent(API.SessionTarget.self, forKey: .`target`) ?? API.SessionTarget()
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`sessionId`, forKey: .`sessionId`)
            if defaults || `ticket` != "" { try c.encode(`ticket`, forKey: .`ticket`) }
            try c.encode(`endpoints`, forKey: .`endpoints`)
            try c.encode(`connectTimeoutMs`, forKey: .`connectTimeoutMs`)
            try c.encode(`retryDelayMs`, forKey: .`retryDelayMs`)
            if defaults || `target` != API.SessionTarget() { try c.encode(`target`, forKey: .`target`) }
        }
    }

    public struct AssistJoinRequest: Codable, Equatable, Sendable {
        public var `connectId`: String
        public var `deviceId`: String
        public var `pake`: [String]
        public init(`connectId`: String = "", `deviceId`: String = "", `pake`: [String] = []) {
            self.`connectId` = `connectId`
            self.`deviceId` = `deviceId`
            self.`pake` = `pake`
        }
        private enum CodingKeys: String, CodingKey {
            case `connectId` = "connect_id"
            case `deviceId` = "device_id"
            case `pake` = "pake"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `connectId` = try c.decodeIfPresent(String.self, forKey: .`connectId`) ?? ""
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `pake` = try c.decodeIfPresent([String].self, forKey: .`pake`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `connectId` != "" { try c.encode(`connectId`, forKey: .`connectId`) }
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `pake` != [] { try c.encode(`pake`, forKey: .`pake`) }
        }
    }

    public struct AssistHost: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public var `platform`: Platform
        public var `version`: String
        public var `publicKey`: String
        public init(`deviceId`: String = "", `alias`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `publicKey`: String = "") {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`publicKey` = `publicKey`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
            case `platform` = "platform"
            case `version` = "version"
            case `publicKey` = "public_key"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
        }
    }

    public struct AssistPending: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `mode`: API.AssistMode
        public var `trusted`: Bool
        public var `pake`: [String]
        public var `keyConfirm`: [String]
        public init(`requestId`: String, `mode`: API.AssistMode, `trusted`: Bool = false, `pake`: [String] = [], `keyConfirm`: [String] = []) {
            self.`requestId` = `requestId`
            self.`mode` = `mode`
            self.`trusted` = `trusted`
            self.`pake` = `pake`
            self.`keyConfirm` = `keyConfirm`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `mode` = "mode"
            case `trusted` = "trusted"
            case `pake` = "pake"
            case `keyConfirm` = "key_confirm"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
            `mode` = try c.decode(API.AssistMode.self, forKey: .`mode`)
            `trusted` = try c.decodeIfPresent(Bool.self, forKey: .`trusted`) ?? false
            `pake` = try c.decodeIfPresent([String].self, forKey: .`pake`) ?? []
            `keyConfirm` = try c.decodeIfPresent([String].self, forKey: .`keyConfirm`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
            try c.encode(`mode`, forKey: .`mode`)
            if defaults || `trusted` != false { try c.encode(`trusted`, forKey: .`trusted`) }
            if defaults || `pake` != [] { try c.encode(`pake`, forKey: .`pake`) }
            if defaults || `keyConfirm` != [] { try c.encode(`keyConfirm`, forKey: .`keyConfirm`) }
        }
    }

    public struct AssistAcceptRequest: Codable, Equatable, Sendable {
        public var `keyConfirm`: String
        public var `visit`: String
        public init(`keyConfirm`: String = "", `visit`: String = "") {
            self.`keyConfirm` = `keyConfirm`
            self.`visit` = `visit`
        }
        private enum CodingKeys: String, CodingKey {
            case `keyConfirm` = "key_confirm"
            case `visit` = "visit"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `keyConfirm` = try c.decodeIfPresent(String.self, forKey: .`keyConfirm`) ?? ""
            `visit` = try c.decodeIfPresent(String.self, forKey: .`visit`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `keyConfirm` != "" { try c.encode(`keyConfirm`, forKey: .`keyConfirm`) }
            if defaults || `visit` != "" { try c.encode(`visit`, forKey: .`visit`) }
        }
    }

    public struct AssistJoin: Codable, Equatable, Sendable {
        public var `sessionId`: String
        public var `ticket`: String
        public var `endpoints`: [String]
        public var `connectTimeoutMs`: UInt32
        public var `retryDelayMs`: UInt32
        public var `target`: API.SessionTarget
        public var `host`: API.AssistHost
        public init(`sessionId`: String, `ticket`: String = "", `endpoints`: [String], `connectTimeoutMs`: UInt32, `retryDelayMs`: UInt32, `target`: API.SessionTarget = API.SessionTarget(), `host`: API.AssistHost) {
            self.`sessionId` = `sessionId`
            self.`ticket` = `ticket`
            self.`endpoints` = `endpoints`
            self.`connectTimeoutMs` = `connectTimeoutMs`
            self.`retryDelayMs` = `retryDelayMs`
            self.`target` = `target`
            self.`host` = `host`
        }
        private enum CodingKeys: String, CodingKey {
            case `sessionId` = "session_id"
            case `ticket` = "ticket"
            case `endpoints` = "endpoints"
            case `connectTimeoutMs` = "connect_timeout_ms"
            case `retryDelayMs` = "retry_delay_ms"
            case `target` = "target"
            case `host` = "host"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `sessionId` = try c.decode(String.self, forKey: .`sessionId`)
            `ticket` = try c.decodeIfPresent(String.self, forKey: .`ticket`) ?? ""
            `endpoints` = try c.decode([String].self, forKey: .`endpoints`)
            `connectTimeoutMs` = try c.decode(UInt32.self, forKey: .`connectTimeoutMs`)
            `retryDelayMs` = try c.decode(UInt32.self, forKey: .`retryDelayMs`)
            `target` = try c.decodeIfPresent(API.SessionTarget.self, forKey: .`target`) ?? API.SessionTarget()
            `host` = try c.decode(API.AssistHost.self, forKey: .`host`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`sessionId`, forKey: .`sessionId`)
            if defaults || `ticket` != "" { try c.encode(`ticket`, forKey: .`ticket`) }
            try c.encode(`endpoints`, forKey: .`endpoints`)
            try c.encode(`connectTimeoutMs`, forKey: .`connectTimeoutMs`)
            try c.encode(`retryDelayMs`, forKey: .`retryDelayMs`)
            if defaults || `target` != API.SessionTarget() { try c.encode(`target`, forKey: .`target`) }
            try c.encode(`host`, forKey: .`host`)
        }
    }

    public struct AssistPakeReply: Codable, Equatable, Sendable {
        public var `allowed`: Bool
        public var `mode`: API.AssistMode
        public var `pake`: [String]
        public var `keyConfirm`: [String]
        public var `trusted`: Bool
        public init(`allowed`: Bool, `mode`: API.AssistMode, `pake`: [String] = [], `keyConfirm`: [String] = [], `trusted`: Bool = false) {
            self.`allowed` = `allowed`
            self.`mode` = `mode`
            self.`pake` = `pake`
            self.`keyConfirm` = `keyConfirm`
            self.`trusted` = `trusted`
        }
        private enum CodingKeys: String, CodingKey {
            case `allowed` = "allowed"
            case `mode` = "mode"
            case `pake` = "pake"
            case `keyConfirm` = "key_confirm"
            case `trusted` = "trusted"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `allowed` = try c.decode(Bool.self, forKey: .`allowed`)
            `mode` = try c.decode(API.AssistMode.self, forKey: .`mode`)
            `pake` = try c.decodeIfPresent([String].self, forKey: .`pake`) ?? []
            `keyConfirm` = try c.decodeIfPresent([String].self, forKey: .`keyConfirm`) ?? []
            `trusted` = try c.decodeIfPresent(Bool.self, forKey: .`trusted`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`allowed`, forKey: .`allowed`)
            try c.encode(`mode`, forKey: .`mode`)
            if defaults || `pake` != [] { try c.encode(`pake`, forKey: .`pake`) }
            if defaults || `keyConfirm` != [] { try c.encode(`keyConfirm`, forKey: .`keyConfirm`) }
            if defaults || `trusted` != false { try c.encode(`trusted`, forKey: .`trusted`) }
        }
    }

    public struct AssistDecision: Codable, Equatable, Sendable {
        public var `allowed`: Bool
        public var `refusal`: API.AssistRefusal?
        public var `trusted`: Bool
        public init(`allowed`: Bool, `refusal`: API.AssistRefusal? = nil, `trusted`: Bool = false) {
            self.`allowed` = `allowed`
            self.`refusal` = `refusal`
            self.`trusted` = `trusted`
        }
        private enum CodingKeys: String, CodingKey {
            case `allowed` = "allowed"
            case `refusal` = "refusal"
            case `trusted` = "trusted"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `allowed` = try c.decode(Bool.self, forKey: .`allowed`)
            `refusal` = try c.decodeIfPresent(API.AssistRefusal.self, forKey: .`refusal`)
            `trusted` = try c.decodeIfPresent(Bool.self, forKey: .`trusted`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`allowed`, forKey: .`allowed`)
            try c.encodeIfPresent(`refusal`, forKey: .`refusal`)
            if defaults || `trusted` != false { try c.encode(`trusted`, forKey: .`trusted`) }
        }
    }

    public struct FriendAccess: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `publicKey`: String
        public var `alias`: String
        public var `userId`: String
        public var `nickname`: String
        public var `grants`: [String]
        public init(`deviceId`: String = "", `publicKey`: String = "", `alias`: String = "", `userId`: String = "", `nickname`: String = "", `grants`: [String] = []) {
            self.`deviceId` = `deviceId`
            self.`publicKey` = `publicKey`
            self.`alias` = `alias`
            self.`userId` = `userId`
            self.`nickname` = `nickname`
            self.`grants` = `grants`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `publicKey` = "public_key"
            case `alias` = "alias"
            case `userId` = "user_id"
            case `nickname` = "nickname"
            case `grants` = "grants"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `userId` = try c.decodeIfPresent(String.self, forKey: .`userId`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
            `grants` = try c.decodeIfPresent([String].self, forKey: .`grants`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `userId` != "" { try c.encode(`userId`, forKey: .`userId`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
            if defaults || `grants` != [] { try c.encode(`grants`, forKey: .`grants`) }
        }
    }

    public struct FriendAccessList: Codable, Equatable, Sendable {
        public var `devices`: [API.FriendAccess]
        public init(`devices`: [API.FriendAccess] = []) {
            self.`devices` = `devices`
        }
        private enum CodingKeys: String, CodingKey {
            case `devices` = "devices"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `devices` = try c.decodeIfPresent([API.FriendAccess].self, forKey: .`devices`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `devices` != [] { try c.encode(`devices`, forKey: .`devices`) }
        }
    }

    public struct SavedDevice: Codable, Equatable, Sendable {
        public var `publisherDeviceId`: String
        public var `connectId`: String
        public var `remark`: String
        public var `isFavorite`: Bool
        public var `lastConnectedAt`: Int64?
        public var `favoritedAt`: Int64?
        public var `publicKey`: String
        public init(`publisherDeviceId`: String = "", `connectId`: String = "", `remark`: String = "", `isFavorite`: Bool = false, `lastConnectedAt`: Int64? = nil, `favoritedAt`: Int64? = nil, `publicKey`: String = "") {
            self.`publisherDeviceId` = `publisherDeviceId`
            self.`connectId` = `connectId`
            self.`remark` = `remark`
            self.`isFavorite` = `isFavorite`
            self.`lastConnectedAt` = `lastConnectedAt`
            self.`favoritedAt` = `favoritedAt`
            self.`publicKey` = `publicKey`
        }
        private enum CodingKeys: String, CodingKey {
            case `publisherDeviceId` = "publisher_device_id"
            case `connectId` = "connect_id"
            case `remark` = "remark"
            case `isFavorite` = "is_favorite"
            case `lastConnectedAt` = "last_connected_at"
            case `favoritedAt` = "favorited_at"
            case `publicKey` = "public_key"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `publisherDeviceId` = try c.decodeIfPresent(String.self, forKey: .`publisherDeviceId`) ?? ""
            `connectId` = try c.decodeIfPresent(String.self, forKey: .`connectId`) ?? ""
            `remark` = try c.decodeIfPresent(String.self, forKey: .`remark`) ?? ""
            `isFavorite` = try c.decodeIfPresent(Bool.self, forKey: .`isFavorite`) ?? false
            `lastConnectedAt` = try c.decodeIfPresent(Int64.self, forKey: .`lastConnectedAt`)
            `favoritedAt` = try c.decodeIfPresent(Int64.self, forKey: .`favoritedAt`)
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `publisherDeviceId` != "" { try c.encode(`publisherDeviceId`, forKey: .`publisherDeviceId`) }
            if defaults || `connectId` != "" { try c.encode(`connectId`, forKey: .`connectId`) }
            if defaults || `remark` != "" { try c.encode(`remark`, forKey: .`remark`) }
            if defaults || `isFavorite` != false { try c.encode(`isFavorite`, forKey: .`isFavorite`) }
            try c.encodeIfPresent(`lastConnectedAt`, forKey: .`lastConnectedAt`)
            try c.encodeIfPresent(`favoritedAt`, forKey: .`favoritedAt`)
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
        }
    }

    public struct SavedList: Codable, Equatable, Sendable {
        public var `saved`: [API.SavedDevice]
        public init(`saved`: [API.SavedDevice] = []) {
            self.`saved` = `saved`
        }
        private enum CodingKeys: String, CodingKey {
            case `saved` = "saved"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `saved` = try c.decodeIfPresent([API.SavedDevice].self, forKey: .`saved`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `saved` != [] { try c.encode(`saved`, forKey: .`saved`) }
        }
    }

    public struct FavoriteItem: Codable, Equatable, Sendable {
        public var `connectId`: String
        public var `remark`: String
        public var `favoritedAt`: Int64
        public init(`connectId`: String, `remark`: String, `favoritedAt`: Int64) {
            self.`connectId` = `connectId`
            self.`remark` = `remark`
            self.`favoritedAt` = `favoritedAt`
        }
        private enum CodingKeys: String, CodingKey {
            case `connectId` = "connect_id"
            case `remark` = "remark"
            case `favoritedAt` = "favorited_at"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `connectId` = try c.decode(String.self, forKey: .`connectId`)
            `remark` = try c.decode(String.self, forKey: .`remark`)
            `favoritedAt` = try c.decode(Int64.self, forKey: .`favoritedAt`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`connectId`, forKey: .`connectId`)
            try c.encode(`remark`, forKey: .`remark`)
            try c.encode(`favoritedAt`, forKey: .`favoritedAt`)
        }
    }

    public struct FavoritesRequest: Codable, Equatable, Sendable {
        public var `favorites`: [API.FavoriteItem]
        public init(`favorites`: [API.FavoriteItem]) {
            self.`favorites` = `favorites`
        }
        private enum CodingKeys: String, CodingKey {
            case `favorites` = "favorites"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `favorites` = try c.decode([API.FavoriteItem].self, forKey: .`favorites`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`favorites`, forKey: .`favorites`)
        }
    }

    public struct AssistIdentity: Codable, Equatable, Sendable {
        public var `connectId`: String
        public init(`connectId`: String) {
            self.`connectId` = `connectId`
        }
        private enum CodingKeys: String, CodingKey {
            case `connectId` = "connect_id"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `connectId` = try c.decode(String.self, forKey: .`connectId`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`connectId`, forKey: .`connectId`)
        }
    }

    public struct PowerRequest: Codable, Equatable, Sendable {
        public var `action`: API.PowerAction
        public init(`action`: API.PowerAction) {
            self.`action` = `action`
        }
        private enum CodingKeys: String, CodingKey {
            case `action` = "action"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `action` = try c.decode(API.PowerAction.self, forKey: .`action`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`action`, forKey: .`action`)
        }
    }

    public struct PowerReceipt: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `currentDeviceInSameNetwork`: Bool?
        public var `assistCount`: UInt32?
        public var `target`: API.WolTarget?
        public init(`requestId`: String = "", `currentDeviceInSameNetwork`: Bool? = nil, `assistCount`: UInt32? = nil, `target`: API.WolTarget? = nil) {
            self.`requestId` = `requestId`
            self.`currentDeviceInSameNetwork` = `currentDeviceInSameNetwork`
            self.`assistCount` = `assistCount`
            self.`target` = `target`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `currentDeviceInSameNetwork` = "current_device_in_same_network"
            case `assistCount` = "assist_count"
            case `target` = "target"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decodeIfPresent(String.self, forKey: .`requestId`) ?? ""
            `currentDeviceInSameNetwork` = try c.decodeIfPresent(Bool.self, forKey: .`currentDeviceInSameNetwork`)
            `assistCount` = try c.decodeIfPresent(UInt32.self, forKey: .`assistCount`)
            `target` = try c.decodeIfPresent(API.WolTarget.self, forKey: .`target`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `requestId` != "" { try c.encode(`requestId`, forKey: .`requestId`) }
            try c.encodeIfPresent(`currentDeviceInSameNetwork`, forKey: .`currentDeviceInSameNetwork`)
            try c.encodeIfPresent(`assistCount`, forKey: .`assistCount`)
            try c.encodeIfPresent(`target`, forKey: .`target`)
        }
    }

    public struct WolTarget: Codable, Equatable, Sendable {
        public var `mac`: String
        public var `innerIp`: String
        public var `subnetMask`: String
        public init(`mac`: String = "", `innerIp`: String = "", `subnetMask`: String = "") {
            self.`mac` = `mac`
            self.`innerIp` = `innerIp`
            self.`subnetMask` = `subnetMask`
        }
        private enum CodingKeys: String, CodingKey {
            case `mac` = "mac"
            case `innerIp` = "inner_ip"
            case `subnetMask` = "subnet_mask"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `mac` = try c.decodeIfPresent(String.self, forKey: .`mac`) ?? ""
            `innerIp` = try c.decodeIfPresent(String.self, forKey: .`innerIp`) ?? ""
            `subnetMask` = try c.decodeIfPresent(String.self, forKey: .`subnetMask`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `mac` != "" { try c.encode(`mac`, forKey: .`mac`) }
            if defaults || `innerIp` != "" { try c.encode(`innerIp`, forKey: .`innerIp`) }
            if defaults || `subnetMask` != "" { try c.encode(`subnetMask`, forKey: .`subnetMask`) }
        }
    }

    public struct PowerResult: Codable, Equatable, Sendable {
        public var `code`: Int
        public var `message`: String
        public init(`code`: Int, `message`: String = "") {
            self.`code` = `code`
            self.`message` = `message`
        }
        private enum CodingKeys: String, CodingKey {
            case `code` = "code"
            case `message` = "message"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `code` = try c.decode(Int.self, forKey: .`code`)
            `message` = try c.decodeIfPresent(String.self, forKey: .`message`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`code`, forKey: .`code`)
            if defaults || `message` != "" { try c.encode(`message`, forKey: .`message`) }
        }
    }

    public struct RecordParty: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `name`: String
        public var `userId`: String
        public var `username`: String
        public var `nickname`: String
        public var `platform`: Platform
        public init(`deviceId`: String = "", `name`: String = "", `userId`: String = "", `username`: String = "", `nickname`: String = "", `platform`: Platform = Platform.`windows`) {
            self.`deviceId` = `deviceId`
            self.`name` = `name`
            self.`userId` = `userId`
            self.`username` = `username`
            self.`nickname` = `nickname`
            self.`platform` = `platform`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `name` = "name"
            case `userId` = "user_id"
            case `username` = "username"
            case `nickname` = "nickname"
            case `platform` = "platform"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `userId` = try c.decodeIfPresent(String.self, forKey: .`userId`) ?? ""
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `userId` != "" { try c.encode(`userId`, forKey: .`userId`) }
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
        }
    }

    public struct ViewerReport: Codable, Equatable, Sendable {
        public var `route`: String
        public var `relay`: String
        public var `seconds`: UInt32
        public var `width`: UInt32
        public var `height`: UInt32
        public var `fps`: Float
        public var `rttMs`: UInt32
        public var `stalls`: UInt32
        public var `reconnects`: UInt32
        public init(`route`: String = "", `relay`: String = "", `seconds`: UInt32 = 0, `width`: UInt32 = 0, `height`: UInt32 = 0, `fps`: Float = 0, `rttMs`: UInt32 = 0, `stalls`: UInt32 = 0, `reconnects`: UInt32 = 0) {
            self.`route` = `route`
            self.`relay` = `relay`
            self.`seconds` = `seconds`
            self.`width` = `width`
            self.`height` = `height`
            self.`fps` = `fps`
            self.`rttMs` = `rttMs`
            self.`stalls` = `stalls`
            self.`reconnects` = `reconnects`
        }
        private enum CodingKeys: String, CodingKey {
            case `route` = "route"
            case `relay` = "relay"
            case `seconds` = "seconds"
            case `width` = "width"
            case `height` = "height"
            case `fps` = "fps"
            case `rttMs` = "rtt_ms"
            case `stalls` = "stalls"
            case `reconnects` = "reconnects"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `route` = try c.decodeIfPresent(String.self, forKey: .`route`) ?? ""
            `relay` = try c.decodeIfPresent(String.self, forKey: .`relay`) ?? ""
            `seconds` = try c.decodeIfPresent(UInt32.self, forKey: .`seconds`) ?? 0
            `width` = try c.decodeIfPresent(UInt32.self, forKey: .`width`) ?? 0
            `height` = try c.decodeIfPresent(UInt32.self, forKey: .`height`) ?? 0
            `fps` = try c.decodeIfPresent(Float.self, forKey: .`fps`) ?? 0
            `rttMs` = try c.decodeIfPresent(UInt32.self, forKey: .`rttMs`) ?? 0
            `stalls` = try c.decodeIfPresent(UInt32.self, forKey: .`stalls`) ?? 0
            `reconnects` = try c.decodeIfPresent(UInt32.self, forKey: .`reconnects`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `route` != "" { try c.encode(`route`, forKey: .`route`) }
            if defaults || `relay` != "" { try c.encode(`relay`, forKey: .`relay`) }
            if defaults || `seconds` != 0 { try c.encode(`seconds`, forKey: .`seconds`) }
            if defaults || `width` != 0 { try c.encode(`width`, forKey: .`width`) }
            if defaults || `height` != 0 { try c.encode(`height`, forKey: .`height`) }
            if defaults || `fps` != 0 { try c.encode(`fps`, forKey: .`fps`) }
            if defaults || `rttMs` != 0 { try c.encode(`rttMs`, forKey: .`rttMs`) }
            if defaults || `stalls` != 0 { try c.encode(`stalls`, forKey: .`stalls`) }
            if defaults || `reconnects` != 0 { try c.encode(`reconnects`, forKey: .`reconnects`) }
        }
    }

    public struct FileRecord: Codable, Equatable, Sendable {
        public var `name`: String
        public var `count`: UInt32
        public var `bytes`: UInt64
        public var `upload`: Bool
        public var `outcome`: API.FileOutcome
        public init(`name`: String = "", `count`: UInt32 = 0, `bytes`: UInt64 = 0, `upload`: Bool = false, `outcome`: API.FileOutcome = API.FileOutcome.`done`) {
            self.`name` = `name`
            self.`count` = `count`
            self.`bytes` = `bytes`
            self.`upload` = `upload`
            self.`outcome` = `outcome`
        }
        private enum CodingKeys: String, CodingKey {
            case `name` = "name"
            case `count` = "count"
            case `bytes` = "bytes"
            case `upload` = "upload"
            case `outcome` = "outcome"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `name` = try c.decodeIfPresent(String.self, forKey: .`name`) ?? ""
            `count` = try c.decodeIfPresent(UInt32.self, forKey: .`count`) ?? 0
            `bytes` = try c.decodeIfPresent(UInt64.self, forKey: .`bytes`) ?? 0
            `upload` = try c.decodeIfPresent(Bool.self, forKey: .`upload`) ?? false
            `outcome` = try c.decodeIfPresent(API.FileOutcome.self, forKey: .`outcome`) ?? API.FileOutcome.`done`
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `name` != "" { try c.encode(`name`, forKey: .`name`) }
            if defaults || `count` != 0 { try c.encode(`count`, forKey: .`count`) }
            if defaults || `bytes` != 0 { try c.encode(`bytes`, forKey: .`bytes`) }
            if defaults || `upload` != false { try c.encode(`upload`, forKey: .`upload`) }
            if defaults || `outcome` != API.FileOutcome.`done` { try c.encode(`outcome`, forKey: .`outcome`) }
        }
    }

    public struct HostReport: Codable, Equatable, Sendable {
        public var `controlled`: Bool
        public var `camera`: Bool
        public var `files`: [API.FileRecord]
        public var `moreFiles`: UInt32
        public var `ports`: [String]
        public init(`controlled`: Bool = false, `camera`: Bool = false, `files`: [API.FileRecord] = [], `moreFiles`: UInt32 = 0, `ports`: [String] = []) {
            self.`controlled` = `controlled`
            self.`camera` = `camera`
            self.`files` = `files`
            self.`moreFiles` = `moreFiles`
            self.`ports` = `ports`
        }
        private enum CodingKeys: String, CodingKey {
            case `controlled` = "controlled"
            case `camera` = "camera"
            case `files` = "files"
            case `moreFiles` = "more_files"
            case `ports` = "ports"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `controlled` = try c.decodeIfPresent(Bool.self, forKey: .`controlled`) ?? false
            `camera` = try c.decodeIfPresent(Bool.self, forKey: .`camera`) ?? false
            `files` = try c.decodeIfPresent([API.FileRecord].self, forKey: .`files`) ?? []
            `moreFiles` = try c.decodeIfPresent(UInt32.self, forKey: .`moreFiles`) ?? 0
            `ports` = try c.decodeIfPresent([String].self, forKey: .`ports`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `controlled` != false { try c.encode(`controlled`, forKey: .`controlled`) }
            if defaults || `camera` != false { try c.encode(`camera`, forKey: .`camera`) }
            if defaults || `files` != [] { try c.encode(`files`, forKey: .`files`) }
            if defaults || `moreFiles` != 0 { try c.encode(`moreFiles`, forKey: .`moreFiles`) }
            if defaults || `ports` != [] { try c.encode(`ports`, forKey: .`ports`) }
        }
    }

    public struct DirectRecord: Codable, Equatable, Sendable {
        public var `startedAt`: Int64
        public var `endedAt`: Int64
        public var `relation`: API.Relation
        public var `purpose`: API.Purpose
        public var `admission`: String
        public var `hostName`: String
        public var `controllerName`: String
        public var `controllerPlatform`: Platform
        public init(`startedAt`: Int64 = 0, `endedAt`: Int64 = 0, `relation`: API.Relation = API.Relation.`own`, `purpose`: API.Purpose = API.Purpose.`desktop`, `admission`: String = "", `hostName`: String = "", `controllerName`: String = "", `controllerPlatform`: Platform = Platform.`windows`) {
            self.`startedAt` = `startedAt`
            self.`endedAt` = `endedAt`
            self.`relation` = `relation`
            self.`purpose` = `purpose`
            self.`admission` = `admission`
            self.`hostName` = `hostName`
            self.`controllerName` = `controllerName`
            self.`controllerPlatform` = `controllerPlatform`
        }
        private enum CodingKeys: String, CodingKey {
            case `startedAt` = "started_at"
            case `endedAt` = "ended_at"
            case `relation` = "relation"
            case `purpose` = "purpose"
            case `admission` = "admission"
            case `hostName` = "host_name"
            case `controllerName` = "controller_name"
            case `controllerPlatform` = "controller_platform"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `startedAt` = try c.decodeIfPresent(Int64.self, forKey: .`startedAt`) ?? 0
            `endedAt` = try c.decodeIfPresent(Int64.self, forKey: .`endedAt`) ?? 0
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `purpose` = try c.decodeIfPresent(API.Purpose.self, forKey: .`purpose`) ?? API.Purpose.`desktop`
            `admission` = try c.decodeIfPresent(String.self, forKey: .`admission`) ?? ""
            `hostName` = try c.decodeIfPresent(String.self, forKey: .`hostName`) ?? ""
            `controllerName` = try c.decodeIfPresent(String.self, forKey: .`controllerName`) ?? ""
            `controllerPlatform` = try c.decodeIfPresent(Platform.self, forKey: .`controllerPlatform`) ?? Platform.`windows`
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `startedAt` != 0 { try c.encode(`startedAt`, forKey: .`startedAt`) }
            if defaults || `endedAt` != 0 { try c.encode(`endedAt`, forKey: .`endedAt`) }
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `purpose` != API.Purpose.`desktop` { try c.encode(`purpose`, forKey: .`purpose`) }
            if defaults || `admission` != "" { try c.encode(`admission`, forKey: .`admission`) }
            if defaults || `hostName` != "" { try c.encode(`hostName`, forKey: .`hostName`) }
            if defaults || `controllerName` != "" { try c.encode(`controllerName`, forKey: .`controllerName`) }
            if defaults || `controllerPlatform` != Platform.`windows` { try c.encode(`controllerPlatform`, forKey: .`controllerPlatform`) }
        }
    }

    public struct RecordReport: Codable, Equatable, Sendable {
        public var `visit`: String
        public var `hostDeviceId`: String
        public var `controllerDeviceId`: String
        public var `direct`: API.DirectRecord?
        public var `viewer`: API.ViewerReport?
        public var `host`: API.HostReport?
        public init(`visit`: String = "", `hostDeviceId`: String = "", `controllerDeviceId`: String = "", `direct`: API.DirectRecord? = nil, `viewer`: API.ViewerReport? = nil, `host`: API.HostReport? = nil) {
            self.`visit` = `visit`
            self.`hostDeviceId` = `hostDeviceId`
            self.`controllerDeviceId` = `controllerDeviceId`
            self.`direct` = `direct`
            self.`viewer` = `viewer`
            self.`host` = `host`
        }
        private enum CodingKeys: String, CodingKey {
            case `visit` = "visit"
            case `hostDeviceId` = "host_device_id"
            case `controllerDeviceId` = "controller_device_id"
            case `direct` = "direct"
            case `viewer` = "viewer"
            case `host` = "host"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `visit` = try c.decodeIfPresent(String.self, forKey: .`visit`) ?? ""
            `hostDeviceId` = try c.decodeIfPresent(String.self, forKey: .`hostDeviceId`) ?? ""
            `controllerDeviceId` = try c.decodeIfPresent(String.self, forKey: .`controllerDeviceId`) ?? ""
            `direct` = try c.decodeIfPresent(API.DirectRecord.self, forKey: .`direct`)
            `viewer` = try c.decodeIfPresent(API.ViewerReport.self, forKey: .`viewer`)
            `host` = try c.decodeIfPresent(API.HostReport.self, forKey: .`host`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `visit` != "" { try c.encode(`visit`, forKey: .`visit`) }
            if defaults || `hostDeviceId` != "" { try c.encode(`hostDeviceId`, forKey: .`hostDeviceId`) }
            if defaults || `controllerDeviceId` != "" { try c.encode(`controllerDeviceId`, forKey: .`controllerDeviceId`) }
            try c.encodeIfPresent(`direct`, forKey: .`direct`)
            try c.encodeIfPresent(`viewer`, forKey: .`viewer`)
            try c.encodeIfPresent(`host`, forKey: .`host`)
        }
    }

    public struct ConnectionRecord: Codable, Equatable, Sendable {
        public var `id`: Int64
        public var `host`: API.RecordParty
        public var `controller`: API.RecordParty
        public var `relation`: API.Relation
        public var `admission`: String
        public var `purpose`: API.Purpose
        public var `direct`: Bool
        public var `ip`: String
        public var `startedAt`: Int64
        public var `endedAt`: Int64?
        public var `outcome`: API.RecordOutcome
        public var `endReason`: String
        public var `reconnects`: UInt32
        public var `viewer`: API.ViewerReport?
        public var `hostReport`: API.HostReport?
        public init(`id`: Int64 = 0, `host`: API.RecordParty = API.RecordParty(), `controller`: API.RecordParty = API.RecordParty(), `relation`: API.Relation = API.Relation.`own`, `admission`: String = "", `purpose`: API.Purpose = API.Purpose.`desktop`, `direct`: Bool = false, `ip`: String = "", `startedAt`: Int64 = 0, `endedAt`: Int64? = nil, `outcome`: API.RecordOutcome = API.RecordOutcome.`open`, `endReason`: String = "", `reconnects`: UInt32 = 0, `viewer`: API.ViewerReport? = nil, `hostReport`: API.HostReport? = nil) {
            self.`id` = `id`
            self.`host` = `host`
            self.`controller` = `controller`
            self.`relation` = `relation`
            self.`admission` = `admission`
            self.`purpose` = `purpose`
            self.`direct` = `direct`
            self.`ip` = `ip`
            self.`startedAt` = `startedAt`
            self.`endedAt` = `endedAt`
            self.`outcome` = `outcome`
            self.`endReason` = `endReason`
            self.`reconnects` = `reconnects`
            self.`viewer` = `viewer`
            self.`hostReport` = `hostReport`
        }
        private enum CodingKeys: String, CodingKey {
            case `id` = "id"
            case `host` = "host"
            case `controller` = "controller"
            case `relation` = "relation"
            case `admission` = "admission"
            case `purpose` = "purpose"
            case `direct` = "direct"
            case `ip` = "ip"
            case `startedAt` = "started_at"
            case `endedAt` = "ended_at"
            case `outcome` = "outcome"
            case `endReason` = "end_reason"
            case `reconnects` = "reconnects"
            case `viewer` = "viewer"
            case `hostReport` = "host_report"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `id` = try c.decodeIfPresent(Int64.self, forKey: .`id`) ?? 0
            `host` = try c.decodeIfPresent(API.RecordParty.self, forKey: .`host`) ?? API.RecordParty()
            `controller` = try c.decodeIfPresent(API.RecordParty.self, forKey: .`controller`) ?? API.RecordParty()
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `admission` = try c.decodeIfPresent(String.self, forKey: .`admission`) ?? ""
            `purpose` = try c.decodeIfPresent(API.Purpose.self, forKey: .`purpose`) ?? API.Purpose.`desktop`
            `direct` = try c.decodeIfPresent(Bool.self, forKey: .`direct`) ?? false
            `ip` = try c.decodeIfPresent(String.self, forKey: .`ip`) ?? ""
            `startedAt` = try c.decodeIfPresent(Int64.self, forKey: .`startedAt`) ?? 0
            `endedAt` = try c.decodeIfPresent(Int64.self, forKey: .`endedAt`)
            `outcome` = try c.decodeIfPresent(API.RecordOutcome.self, forKey: .`outcome`) ?? API.RecordOutcome.`open`
            `endReason` = try c.decodeIfPresent(String.self, forKey: .`endReason`) ?? ""
            `reconnects` = try c.decodeIfPresent(UInt32.self, forKey: .`reconnects`) ?? 0
            `viewer` = try c.decodeIfPresent(API.ViewerReport.self, forKey: .`viewer`)
            `hostReport` = try c.decodeIfPresent(API.HostReport.self, forKey: .`hostReport`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `id` != 0 { try c.encode(`id`, forKey: .`id`) }
            if defaults || `host` != API.RecordParty() { try c.encode(`host`, forKey: .`host`) }
            if defaults || `controller` != API.RecordParty() { try c.encode(`controller`, forKey: .`controller`) }
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `admission` != "" { try c.encode(`admission`, forKey: .`admission`) }
            if defaults || `purpose` != API.Purpose.`desktop` { try c.encode(`purpose`, forKey: .`purpose`) }
            if defaults || `direct` != false { try c.encode(`direct`, forKey: .`direct`) }
            if defaults || `ip` != "" { try c.encode(`ip`, forKey: .`ip`) }
            if defaults || `startedAt` != 0 { try c.encode(`startedAt`, forKey: .`startedAt`) }
            try c.encodeIfPresent(`endedAt`, forKey: .`endedAt`)
            if defaults || `outcome` != API.RecordOutcome.`open` { try c.encode(`outcome`, forKey: .`outcome`) }
            if defaults || `endReason` != "" { try c.encode(`endReason`, forKey: .`endReason`) }
            if defaults || `reconnects` != 0 { try c.encode(`reconnects`, forKey: .`reconnects`) }
            try c.encodeIfPresent(`viewer`, forKey: .`viewer`)
            try c.encodeIfPresent(`hostReport`, forKey: .`hostReport`)
        }
    }

    public struct AccountEvent: Codable, Equatable, Sendable {
        public var `id`: Int64
        public var `at`: Int64
        public var `kind`: String
        public var `actor`: String
        public var `target`: String
        public var `detail`: JSONValue
        public var `ok`: Bool
        public var `ip`: String
        public init(`id`: Int64 = 0, `at`: Int64 = 0, `kind`: String = "", `actor`: String = "", `target`: String = "", `detail`: JSONValue = .null, `ok`: Bool = false, `ip`: String = "") {
            self.`id` = `id`
            self.`at` = `at`
            self.`kind` = `kind`
            self.`actor` = `actor`
            self.`target` = `target`
            self.`detail` = `detail`
            self.`ok` = `ok`
            self.`ip` = `ip`
        }
        private enum CodingKeys: String, CodingKey {
            case `id` = "id"
            case `at` = "at"
            case `kind` = "kind"
            case `actor` = "actor"
            case `target` = "target"
            case `detail` = "detail"
            case `ok` = "ok"
            case `ip` = "ip"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `id` = try c.decodeIfPresent(Int64.self, forKey: .`id`) ?? 0
            `at` = try c.decodeIfPresent(Int64.self, forKey: .`at`) ?? 0
            `kind` = try c.decodeIfPresent(String.self, forKey: .`kind`) ?? ""
            `actor` = try c.decodeIfPresent(String.self, forKey: .`actor`) ?? ""
            `target` = try c.decodeIfPresent(String.self, forKey: .`target`) ?? ""
            `detail` = try c.decodeIfPresent(JSONValue.self, forKey: .`detail`) ?? .null
            `ok` = try c.decodeIfPresent(Bool.self, forKey: .`ok`) ?? false
            `ip` = try c.decodeIfPresent(String.self, forKey: .`ip`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `id` != 0 { try c.encode(`id`, forKey: .`id`) }
            if defaults || `at` != 0 { try c.encode(`at`, forKey: .`at`) }
            if defaults || `kind` != "" { try c.encode(`kind`, forKey: .`kind`) }
            if defaults || `actor` != "" { try c.encode(`actor`, forKey: .`actor`) }
            if defaults || `target` != "" { try c.encode(`target`, forKey: .`target`) }
            if defaults || `detail` != .null { try c.encode(`detail`, forKey: .`detail`) }
            if defaults || `ok` != false { try c.encode(`ok`, forKey: .`ok`) }
            if defaults || `ip` != "" { try c.encode(`ip`, forKey: .`ip`) }
        }
    }

    public struct DeviceEvent: Codable, Equatable, Sendable {
        public var `kind`: String
        public var `deviceId`: String
        public var `deviceName`: String
        public init(`kind`: String = "", `deviceId`: String = "", `deviceName`: String = "") {
            self.`kind` = `kind`
            self.`deviceId` = `deviceId`
            self.`deviceName` = `deviceName`
        }
        private enum CodingKeys: String, CodingKey {
            case `kind` = "kind"
            case `deviceId` = "device_id"
            case `deviceName` = "device_name"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `kind` = try c.decodeIfPresent(String.self, forKey: .`kind`) ?? ""
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `deviceName` = try c.decodeIfPresent(String.self, forKey: .`deviceName`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `kind` != "" { try c.encode(`kind`, forKey: .`kind`) }
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `deviceName` != "" { try c.encode(`deviceName`, forKey: .`deviceName`) }
        }
    }

    public struct Notice: Codable, Equatable, Sendable {
        public var `id`: Int64
        public var `kind`: String
        public var `data`: JSONValue
        public var `createdAt`: Int64
        public var `read`: Bool
        public init(`id`: Int64 = 0, `kind`: String = "", `data`: JSONValue = .null, `createdAt`: Int64 = 0, `read`: Bool = false) {
            self.`id` = `id`
            self.`kind` = `kind`
            self.`data` = `data`
            self.`createdAt` = `createdAt`
            self.`read` = `read`
        }
        private enum CodingKeys: String, CodingKey {
            case `id` = "id"
            case `kind` = "kind"
            case `data` = "data"
            case `createdAt` = "created_at"
            case `read` = "read"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `id` = try c.decodeIfPresent(Int64.self, forKey: .`id`) ?? 0
            `kind` = try c.decodeIfPresent(String.self, forKey: .`kind`) ?? ""
            `data` = try c.decodeIfPresent(JSONValue.self, forKey: .`data`) ?? .null
            `createdAt` = try c.decodeIfPresent(Int64.self, forKey: .`createdAt`) ?? 0
            `read` = try c.decodeIfPresent(Bool.self, forKey: .`read`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `id` != 0 { try c.encode(`id`, forKey: .`id`) }
            if defaults || `kind` != "" { try c.encode(`kind`, forKey: .`kind`) }
            if defaults || `data` != .null { try c.encode(`data`, forKey: .`data`) }
            if defaults || `createdAt` != 0 { try c.encode(`createdAt`, forKey: .`createdAt`) }
            if defaults || `read` != false { try c.encode(`read`, forKey: .`read`) }
        }
    }

    public struct NoticeList: Codable, Equatable, Sendable {
        public var `notices`: [API.Notice]
        public var `unread`: UInt32
        public init(`notices`: [API.Notice] = [], `unread`: UInt32 = 0) {
            self.`notices` = `notices`
            self.`unread` = `unread`
        }
        private enum CodingKeys: String, CodingKey {
            case `notices` = "notices"
            case `unread` = "unread"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `notices` = try c.decodeIfPresent([API.Notice].self, forKey: .`notices`) ?? []
            `unread` = try c.decodeIfPresent(UInt32.self, forKey: .`unread`) ?? 0
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `notices` != [] { try c.encode(`notices`, forKey: .`notices`) }
            if defaults || `unread` != 0 { try c.encode(`unread`, forKey: .`unread`) }
        }
    }

    public struct NoticeRead: Codable, Equatable, Sendable {
        public var `ids`: [Int64]
        public var `all`: Bool
        public init(`ids`: [Int64] = [], `all`: Bool = false) {
            self.`ids` = `ids`
            self.`all` = `all`
        }
        private enum CodingKeys: String, CodingKey {
            case `ids` = "ids"
            case `all` = "all"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `ids` = try c.decodeIfPresent([Int64].self, forKey: .`ids`) ?? []
            `all` = try c.decodeIfPresent(Bool.self, forKey: .`all`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `ids` != [] { try c.encode(`ids`, forKey: .`ids`) }
            if defaults || `all` != false { try c.encode(`all`, forKey: .`all`) }
        }
    }

    public struct NoticeSetting: Codable, Equatable, Sendable {
        public var `kind`: String
        public var `enabled`: Bool
        public init(`kind`: String = "", `enabled`: Bool = false) {
            self.`kind` = `kind`
            self.`enabled` = `enabled`
        }
        private enum CodingKeys: String, CodingKey {
            case `kind` = "kind"
            case `enabled` = "enabled"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `kind` = try c.decodeIfPresent(String.self, forKey: .`kind`) ?? ""
            `enabled` = try c.decodeIfPresent(Bool.self, forKey: .`enabled`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `kind` != "" { try c.encode(`kind`, forKey: .`kind`) }
            if defaults || `enabled` != false { try c.encode(`enabled`, forKey: .`enabled`) }
        }
    }

    public struct NoticeSettings: Codable, Equatable, Sendable {
        public var `settings`: [API.NoticeSetting]
        public init(`settings`: [API.NoticeSetting] = []) {
            self.`settings` = `settings`
        }
        private enum CodingKeys: String, CodingKey {
            case `settings` = "settings"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `settings` = try c.decodeIfPresent([API.NoticeSetting].self, forKey: .`settings`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `settings` != [] { try c.encode(`settings`, forKey: .`settings`) }
        }
    }

    public struct CreateRoomRequest: Codable, Equatable, Sendable {
        public var `sessions`: [String]
        public var `mode`: API.ForwardMode
        public var `offer`: String
        public init(`sessions`: [String], `mode`: API.ForwardMode = API.ForwardMode.`e2ee`, `offer`: String) {
            self.`sessions` = `sessions`
            self.`mode` = `mode`
            self.`offer` = `offer`
        }
        private enum CodingKeys: String, CodingKey {
            case `sessions` = "sessions"
            case `mode` = "mode"
            case `offer` = "offer"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `sessions` = try c.decode([String].self, forKey: .`sessions`)
            `mode` = try c.decodeIfPresent(API.ForwardMode.self, forKey: .`mode`) ?? API.ForwardMode.`e2ee`
            `offer` = try c.decode(String.self, forKey: .`offer`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`sessions`, forKey: .`sessions`)
            if defaults || `mode` != API.ForwardMode.`e2ee` { try c.encode(`mode`, forKey: .`mode`) }
            try c.encode(`offer`, forKey: .`offer`)
        }
    }

    public struct RoomCreated: Codable, Equatable, Sendable {
        public var `room`: String
        public var `mode`: API.ForwardMode
        public var `answer`: String
        public var `node`: String?
        public init(`room`: String, `mode`: API.ForwardMode, `answer`: String, `node`: String? = nil) {
            self.`room` = `room`
            self.`mode` = `mode`
            self.`answer` = `answer`
            self.`node` = `node`
        }
        private enum CodingKeys: String, CodingKey {
            case `room` = "room"
            case `mode` = "mode"
            case `answer` = "answer"
            case `node` = "node"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `room` = try c.decode(String.self, forKey: .`room`)
            `mode` = try c.decode(API.ForwardMode.self, forKey: .`mode`)
            `answer` = try c.decode(String.self, forKey: .`answer`)
            `node` = try c.decodeIfPresent(String.self, forKey: .`node`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`room`, forKey: .`room`)
            try c.encode(`mode`, forKey: .`mode`)
            try c.encode(`answer`, forKey: .`answer`)
            try c.encodeIfPresent(`node`, forKey: .`node`)
        }
    }

    public struct UpdateRoomRequest: Codable, Equatable, Sendable {
        public var `sessions`: [String]?
        public var `offer`: String?
        public init(`sessions`: [String]? = nil, `offer`: String? = nil) {
            self.`sessions` = `sessions`
            self.`offer` = `offer`
        }
        private enum CodingKeys: String, CodingKey {
            case `sessions` = "sessions"
            case `offer` = "offer"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `sessions` = try c.decodeIfPresent([String].self, forKey: .`sessions`)
            `offer` = try c.decodeIfPresent(String.self, forKey: .`offer`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encodeIfPresent(`sessions`, forKey: .`sessions`)
            try c.encodeIfPresent(`offer`, forKey: .`offer`)
        }
    }

    public struct RoomUpdated: Codable, Equatable, Sendable {
        public var `answer`: String?
        public init(`answer`: String? = nil) {
            self.`answer` = `answer`
        }
        private enum CodingKeys: String, CodingKey {
            case `answer` = "answer"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `answer` = try c.decodeIfPresent(String.self, forKey: .`answer`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encodeIfPresent(`answer`, forKey: .`answer`)
        }
    }

    public struct SubscribeRequest: Codable, Equatable, Sendable {
        public var `session`: String
        public var `connection`: UInt32
        public var `offer`: String
        public var `tracks`: [String]?
        public var `layer`: API.ForwardLayer
        public init(`session`: String, `connection`: UInt32, `offer`: String = "", `tracks`: [String]? = nil, `layer`: API.ForwardLayer = API.ForwardLayer.`auto`) {
            self.`session` = `session`
            self.`connection` = `connection`
            self.`offer` = `offer`
            self.`tracks` = `tracks`
            self.`layer` = `layer`
        }
        private enum CodingKeys: String, CodingKey {
            case `session` = "session"
            case `connection` = "connection"
            case `offer` = "offer"
            case `tracks` = "tracks"
            case `layer` = "layer"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `session` = try c.decode(String.self, forKey: .`session`)
            `connection` = try c.decode(UInt32.self, forKey: .`connection`)
            `offer` = try c.decodeIfPresent(String.self, forKey: .`offer`) ?? ""
            `tracks` = try c.decodeIfPresent([String].self, forKey: .`tracks`)
            `layer` = try c.decodeIfPresent(API.ForwardLayer.self, forKey: .`layer`) ?? API.ForwardLayer.`auto`
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`session`, forKey: .`session`)
            try c.encode(`connection`, forKey: .`connection`)
            if defaults || `offer` != "" { try c.encode(`offer`, forKey: .`offer`) }
            try c.encodeIfPresent(`tracks`, forKey: .`tracks`)
            if defaults || `layer` != API.ForwardLayer.`auto` { try c.encode(`layer`, forKey: .`layer`) }
        }
    }

    public struct Subscription: Codable, Equatable, Sendable {
        public var `answer`: String
        public var `mode`: API.ForwardMode
        public init(`answer`: String, `mode`: API.ForwardMode) {
            self.`answer` = `answer`
            self.`mode` = `mode`
        }
        private enum CodingKeys: String, CodingKey {
            case `answer` = "answer"
            case `mode` = "mode"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `answer` = try c.decode(String.self, forKey: .`answer`)
            `mode` = try c.decode(API.ForwardMode.self, forKey: .`mode`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`answer`, forKey: .`answer`)
            try c.encode(`mode`, forKey: .`mode`)
        }
    }
}
