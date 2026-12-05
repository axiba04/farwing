// Ported from android/core-protocol/.../json/realtime/RealtimeDtos.kt.
import Foundation

public enum RealtimeJSON {
    public enum Role: String, Codable, CaseIterable, Sendable {
        case `host` = "host"
        case `controller` = "controller"
    }
    public enum DeviceChangeKind: String, Codable, CaseIterable, Sendable {
        case `added` = "added"
        case `updated` = "updated"
        case `removed` = "removed"
    }
    public enum FriendChangeKind: String, Codable, CaseIterable, Sendable {
        case `requestReceived` = "request_received"
        case `requestAccepted` = "request_accepted"
        case `requestRejected` = "request_rejected"
        case `requestCancelled` = "request_cancelled"
        case `removed` = "removed"
        case `grantsChanged` = "grants_changed"
    }

    public struct Envelope: Codable, Equatable, Sendable {
        public var `v`: UInt32
        public var `type`: String
        public var `id`: String?
        public var `re`: String?
        public var `sid`: String?
        public var `generation`: UInt64?
        public var `data`: JSONValue
        public init(`v`: UInt32 = UInt32(PROTOCOL_VERSION), `type`: String, `id`: String? = nil, `re`: String? = nil, `sid`: String? = nil, `generation`: UInt64? = nil, `data`: JSONValue = .null) {
            self.`v` = `v`
            self.`type` = `type`
            self.`id` = `id`
            self.`re` = `re`
            self.`sid` = `sid`
            self.`generation` = `generation`
            self.`data` = `data`
        }
        private enum CodingKeys: String, CodingKey {
            case `v` = "v"
            case `type` = "type"
            case `id` = "id"
            case `re` = "re"
            case `sid` = "sid"
            case `generation` = "gen"
            case `data` = "data"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `v` = try c.decode(UInt32.self, forKey: .`v`)
            `type` = try c.decode(String.self, forKey: .`type`)
            `id` = try c.decodeIfPresent(String.self, forKey: .`id`)
            `re` = try c.decodeIfPresent(String.self, forKey: .`re`)
            `sid` = try c.decodeIfPresent(String.self, forKey: .`sid`)
            `generation` = try c.decodeIfPresent(UInt64.self, forKey: .`generation`)
            `data` = try c.decodeIfPresent(JSONValue.self, forKey: .`data`) ?? .null
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`v`, forKey: .`v`)
            try c.encode(`type`, forKey: .`type`)
            try c.encodeIfPresent(`id`, forKey: .`id`)
            try c.encodeIfPresent(`re`, forKey: .`re`)
            try c.encodeIfPresent(`sid`, forKey: .`sid`)
            try c.encodeIfPresent(`generation`, forKey: .`generation`)
            if defaults || `data` != .null { try c.encode(`data`, forKey: .`data`) }
        }
    }

    public struct Limits: Codable, Equatable, Sendable {
        public var `maxFrameBytes`: Int
        public var `maxSdpBytes`: Int
        public var `maxCandidates`: Int
        public var `ratePerS`: UInt32
        public init(`maxFrameBytes`: Int, `maxSdpBytes`: Int, `maxCandidates`: Int, `ratePerS`: UInt32) {
            self.`maxFrameBytes` = `maxFrameBytes`
            self.`maxSdpBytes` = `maxSdpBytes`
            self.`maxCandidates` = `maxCandidates`
            self.`ratePerS` = `ratePerS`
        }
        private enum CodingKeys: String, CodingKey {
            case `maxFrameBytes` = "max_frame_bytes"
            case `maxSdpBytes` = "max_sdp_bytes"
            case `maxCandidates` = "max_candidates"
            case `ratePerS` = "rate_per_s"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `maxFrameBytes` = try c.decode(Int.self, forKey: .`maxFrameBytes`)
            `maxSdpBytes` = try c.decode(Int.self, forKey: .`maxSdpBytes`)
            `maxCandidates` = try c.decode(Int.self, forKey: .`maxCandidates`)
            `ratePerS` = try c.decode(UInt32.self, forKey: .`ratePerS`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`maxFrameBytes`, forKey: .`maxFrameBytes`)
            try c.encode(`maxSdpBytes`, forKey: .`maxSdpBytes`)
            try c.encode(`maxCandidates`, forKey: .`maxCandidates`)
            try c.encode(`ratePerS`, forKey: .`ratePerS`)
        }
    }

    public struct Hello: Codable, Equatable, Sendable {
        public var `epoch`: UInt64
        public var `sessionId`: String?
        public var `resumeToken`: String
        public var `heartbeatMs`: UInt32
        public var `idleTimeoutMs`: UInt32
        public var `resumed`: Bool
        public var `probeNodes`: [RealtimeJSON.ProbeNode]
        public init(`epoch`: UInt64 = 0, `sessionId`: String? = nil, `resumeToken`: String, `heartbeatMs`: UInt32, `idleTimeoutMs`: UInt32, `resumed`: Bool = false, `probeNodes`: [RealtimeJSON.ProbeNode] = []) {
            self.`epoch` = `epoch`
            self.`sessionId` = `sessionId`
            self.`resumeToken` = `resumeToken`
            self.`heartbeatMs` = `heartbeatMs`
            self.`idleTimeoutMs` = `idleTimeoutMs`
            self.`resumed` = `resumed`
            self.`probeNodes` = `probeNodes`
        }
        private enum CodingKeys: String, CodingKey {
            case `epoch` = "epoch"
            case `sessionId` = "session_id"
            case `resumeToken` = "resume_token"
            case `heartbeatMs` = "heartbeat_ms"
            case `idleTimeoutMs` = "idle_timeout_ms"
            case `resumed` = "resumed"
            case `probeNodes` = "probe_nodes"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `epoch` = try c.decodeIfPresent(UInt64.self, forKey: .`epoch`) ?? 0
            `sessionId` = try c.decodeIfPresent(String.self, forKey: .`sessionId`)
            `resumeToken` = try c.decode(String.self, forKey: .`resumeToken`)
            `heartbeatMs` = try c.decode(UInt32.self, forKey: .`heartbeatMs`)
            `idleTimeoutMs` = try c.decode(UInt32.self, forKey: .`idleTimeoutMs`)
            `resumed` = try c.decodeIfPresent(Bool.self, forKey: .`resumed`) ?? false
            `probeNodes` = try c.decodeIfPresent([RealtimeJSON.ProbeNode].self, forKey: .`probeNodes`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `epoch` != 0 { try c.encode(`epoch`, forKey: .`epoch`) }
            try c.encodeIfPresent(`sessionId`, forKey: .`sessionId`)
            try c.encode(`resumeToken`, forKey: .`resumeToken`)
            try c.encode(`heartbeatMs`, forKey: .`heartbeatMs`)
            try c.encode(`idleTimeoutMs`, forKey: .`idleTimeoutMs`)
            if defaults || `resumed` != false { try c.encode(`resumed`, forKey: .`resumed`) }
            if defaults || `probeNodes` != [] { try c.encode(`probeNodes`, forKey: .`probeNodes`) }
        }
    }

    public struct ProbeNode: Codable, Equatable, Sendable {
        public var `id`: String
        public var `stun`: String
        public init(`id`: String, `stun`: String) {
            self.`id` = `id`
            self.`stun` = `stun`
        }
        private enum CodingKeys: String, CodingKey {
            case `id` = "id"
            case `stun` = "stun"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `id` = try c.decode(String.self, forKey: .`id`)
            `stun` = try c.decode(String.self, forKey: .`stun`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`id`, forKey: .`id`)
            try c.encode(`stun`, forKey: .`stun`)
        }
    }

    public struct NodesRtt: Codable, Equatable, Sendable {
        public var `rtt`: [String: UInt32?]
        public init(`rtt`: [String: UInt32?]) {
            self.`rtt` = `rtt`
        }
        private enum CodingKeys: String, CodingKey {
            case `rtt` = "rtt"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `rtt` = try c.decode([String: UInt32?].self, forKey: .`rtt`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`rtt`, forKey: .`rtt`)
        }
    }

    public struct Ping: Codable, Equatable, Sendable {
        public var `t`: Int64
        public init(`t`: Int64) {
            self.`t` = `t`
        }
        private enum CodingKeys: String, CodingKey {
            case `t` = "t"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `t` = try c.decode(Int64.self, forKey: .`t`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`t`, forKey: .`t`)
        }
    }

    public struct ResumeRefreshAck: Codable, Equatable, Sendable {
        public var `resumeToken`: String
        public init(`resumeToken`: String) {
            self.`resumeToken` = `resumeToken`
        }
        private enum CodingKeys: String, CodingKey {
            case `resumeToken` = "resume_token"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `resumeToken` = try c.decode(String.self, forKey: .`resumeToken`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`resumeToken`, forKey: .`resumeToken`)
        }
    }

    public struct SessionStart: Codable, Equatable, Sendable {
        public var `attemptId`: String
        public var `options`: SessionJSON.ConnectOptions
        public var `purpose`: API.Purpose?
        public var `visit`: String
        public init(`attemptId`: String, `options`: SessionJSON.ConnectOptions, `purpose`: API.Purpose? = nil, `visit`: String = "") {
            self.`attemptId` = `attemptId`
            self.`options` = `options`
            self.`purpose` = `purpose`
            self.`visit` = `visit`
        }
        private enum CodingKeys: String, CodingKey {
            case `attemptId` = "attempt_id"
            case `options` = "options"
            case `purpose` = "purpose"
            case `visit` = "visit"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `attemptId` = try c.decode(String.self, forKey: .`attemptId`)
            `options` = try c.decode(SessionJSON.ConnectOptions.self, forKey: .`options`)
            `purpose` = try c.decodeIfPresent(API.Purpose.self, forKey: .`purpose`)
            `visit` = try c.decodeIfPresent(String.self, forKey: .`visit`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`attemptId`, forKey: .`attemptId`)
            try c.encode(`options`, forKey: .`options`)
            try c.encodeIfPresent(`purpose`, forKey: .`purpose`)
            if defaults || `visit` != "" { try c.encode(`visit`, forKey: .`visit`) }
        }
    }

    public struct PeerIdentity: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `publicKey`: String
        public init(`deviceId`: String = "", `publicKey`: String = "") {
            self.`deviceId` = `deviceId`
            self.`publicKey` = `publicKey`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `publicKey` = "public_key"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
        }
    }

    public struct IceServer: Codable, Equatable, Sendable {
        public var `urls`: [String]
        public var `username`: String
        public var `credential`: String
        public init(`urls`: [String], `username`: String = "", `credential`: String = "") {
            self.`urls` = `urls`
            self.`username` = `username`
            self.`credential` = `credential`
        }
        private enum CodingKeys: String, CodingKey {
            case `urls` = "urls"
            case `username` = "username"
            case `credential` = "credential"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `urls` = try c.decode([String].self, forKey: .`urls`)
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `credential` = try c.decodeIfPresent(String.self, forKey: .`credential`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`urls`, forKey: .`urls`)
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `credential` != "" { try c.encode(`credential`, forKey: .`credential`) }
        }
    }

    public struct RelayAccess: Codable, Equatable, Sendable {
        public var `allowed`: Bool
        public var `reason`: String?
        public init(`allowed`: Bool = true, `reason`: String? = nil) {
            self.`allowed` = `allowed`
            self.`reason` = `reason`
        }
        private enum CodingKeys: String, CodingKey {
            case `allowed` = "allowed"
            case `reason` = "reason"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `allowed` = try c.decodeIfPresent(Bool.self, forKey: .`allowed`) ?? true
            `reason` = try c.decodeIfPresent(String.self, forKey: .`reason`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `allowed` != true { try c.encode(`allowed`, forKey: .`allowed`) }
            try c.encodeIfPresent(`reason`, forKey: .`reason`)
        }
    }

    public struct SessionStarted: Codable, Equatable, Sendable {
        public var `participantId`: String
        public var `sessionId`: String
        public var `iceServers`: [RealtimeJSON.IceServer]
        public var `forceRelay`: Bool
        public var `relay`: RealtimeJSON.RelayAccess
        public var `host`: RealtimeJSON.PeerIdentity
        public var `relation`: API.Relation
        public var `grants`: [String]
        public init(`participantId`: String, `sessionId`: String, `iceServers`: [RealtimeJSON.IceServer], `forceRelay`: Bool = false, `relay`: RealtimeJSON.RelayAccess = RealtimeJSON.RelayAccess(), `host`: RealtimeJSON.PeerIdentity = RealtimeJSON.PeerIdentity(), `relation`: API.Relation = API.Relation.`own`, `grants`: [String] = []) {
            self.`participantId` = `participantId`
            self.`sessionId` = `sessionId`
            self.`iceServers` = `iceServers`
            self.`forceRelay` = `forceRelay`
            self.`relay` = `relay`
            self.`host` = `host`
            self.`relation` = `relation`
            self.`grants` = `grants`
        }
        private enum CodingKeys: String, CodingKey {
            case `participantId` = "participant_id"
            case `sessionId` = "session_id"
            case `iceServers` = "ice_servers"
            case `forceRelay` = "force_relay"
            case `relay` = "relay"
            case `host` = "host"
            case `relation` = "relation"
            case `grants` = "grants"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `participantId` = try c.decode(String.self, forKey: .`participantId`)
            `sessionId` = try c.decode(String.self, forKey: .`sessionId`)
            `iceServers` = try c.decode([RealtimeJSON.IceServer].self, forKey: .`iceServers`)
            `forceRelay` = try c.decodeIfPresent(Bool.self, forKey: .`forceRelay`) ?? false
            `relay` = try c.decodeIfPresent(RealtimeJSON.RelayAccess.self, forKey: .`relay`) ?? RealtimeJSON.RelayAccess()
            `host` = try c.decodeIfPresent(RealtimeJSON.PeerIdentity.self, forKey: .`host`) ?? RealtimeJSON.PeerIdentity()
            `relation` = try c.decodeIfPresent(API.Relation.self, forKey: .`relation`) ?? API.Relation.`own`
            `grants` = try c.decodeIfPresent([String].self, forKey: .`grants`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`participantId`, forKey: .`participantId`)
            try c.encode(`sessionId`, forKey: .`sessionId`)
            try c.encode(`iceServers`, forKey: .`iceServers`)
            if defaults || `forceRelay` != false { try c.encode(`forceRelay`, forKey: .`forceRelay`) }
            if defaults || `relay` != RealtimeJSON.RelayAccess() { try c.encode(`relay`, forKey: .`relay`) }
            if defaults || `host` != RealtimeJSON.PeerIdentity() { try c.encode(`host`, forKey: .`host`) }
            if defaults || `relation` != API.Relation.`own` { try c.encode(`relation`, forKey: .`relation`) }
            if defaults || `grants` != [] { try c.encode(`grants`, forKey: .`grants`) }
        }
    }

    public struct ControllerInfo: Codable, Equatable, Sendable {
        public var `deviceId`: String
        public var `alias`: String
        public var `userId`: String
        public var `username`: String
        public var `nickname`: String
        public var `platform`: Platform
        public var `version`: String
        public var `publicKey`: String
        public var `capsLimit`: [String]?
        public init(`deviceId`: String = "", `alias`: String = "", `userId`: String = "", `username`: String = "", `nickname`: String = "", `platform`: Platform = Platform.`windows`, `version`: String = "", `publicKey`: String = "", `capsLimit`: [String]? = nil) {
            self.`deviceId` = `deviceId`
            self.`alias` = `alias`
            self.`userId` = `userId`
            self.`username` = `username`
            self.`nickname` = `nickname`
            self.`platform` = `platform`
            self.`version` = `version`
            self.`publicKey` = `publicKey`
            self.`capsLimit` = `capsLimit`
        }
        private enum CodingKeys: String, CodingKey {
            case `deviceId` = "device_id"
            case `alias` = "alias"
            case `userId` = "user_id"
            case `username` = "username"
            case `nickname` = "nickname"
            case `platform` = "platform"
            case `version` = "version"
            case `publicKey` = "public_key"
            case `capsLimit` = "caps_limit"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `deviceId` = try c.decodeIfPresent(String.self, forKey: .`deviceId`) ?? ""
            `alias` = try c.decodeIfPresent(String.self, forKey: .`alias`) ?? ""
            `userId` = try c.decodeIfPresent(String.self, forKey: .`userId`) ?? ""
            `username` = try c.decodeIfPresent(String.self, forKey: .`username`) ?? ""
            `nickname` = try c.decodeIfPresent(String.self, forKey: .`nickname`) ?? ""
            `platform` = try c.decodeIfPresent(Platform.self, forKey: .`platform`) ?? Platform.`windows`
            `version` = try c.decodeIfPresent(String.self, forKey: .`version`) ?? ""
            `publicKey` = try c.decodeIfPresent(String.self, forKey: .`publicKey`) ?? ""
            `capsLimit` = try c.decodeIfPresent([String].self, forKey: .`capsLimit`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `deviceId` != "" { try c.encode(`deviceId`, forKey: .`deviceId`) }
            if defaults || `alias` != "" { try c.encode(`alias`, forKey: .`alias`) }
            if defaults || `userId` != "" { try c.encode(`userId`, forKey: .`userId`) }
            if defaults || `username` != "" { try c.encode(`username`, forKey: .`username`) }
            if defaults || `nickname` != "" { try c.encode(`nickname`, forKey: .`nickname`) }
            if defaults || `platform` != Platform.`windows` { try c.encode(`platform`, forKey: .`platform`) }
            if defaults || `version` != "" { try c.encode(`version`, forKey: .`version`) }
            if defaults || `publicKey` != "" { try c.encode(`publicKey`, forKey: .`publicKey`) }
            try c.encodeIfPresent(`capsLimit`, forKey: .`capsLimit`)
        }
    }

    public struct RtcDescription: Codable, Equatable, Sendable {
        public var `attemptId`: String
        public var `restart`: Bool
        public var `network`: Int
        public var `sdp`: String
        public init(`attemptId`: String, `restart`: Bool = false, `network`: Int = 0, `sdp`: String) {
            self.`attemptId` = `attemptId`
            self.`restart` = `restart`
            self.`network` = `network`
            self.`sdp` = `sdp`
        }
        private enum CodingKeys: String, CodingKey {
            case `attemptId` = "attempt_id"
            case `restart` = "restart"
            case `network` = "network"
            case `sdp` = "sdp"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `attemptId` = try c.decode(String.self, forKey: .`attemptId`)
            `restart` = try c.decodeIfPresent(Bool.self, forKey: .`restart`) ?? false
            `network` = try c.decodeIfPresent(Int.self, forKey: .`network`) ?? 0
            `sdp` = try c.decode(String.self, forKey: .`sdp`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`attemptId`, forKey: .`attemptId`)
            if defaults || `restart` != false { try c.encode(`restart`, forKey: .`restart`) }
            if defaults || `network` != 0 { try c.encode(`network`, forKey: .`network`) }
            try c.encode(`sdp`, forKey: .`sdp`)
        }
    }

    public struct Candidate: Codable, Equatable, Sendable {
        public var `candidate`: String
        public var `sdpMid`: String?
        public var `sdpMlineIndex`: Int?
        public var `usernameFragment`: String?
        public init(`candidate`: String, `sdpMid`: String? = nil, `sdpMlineIndex`: Int? = nil, `usernameFragment`: String? = nil) {
            self.`candidate` = `candidate`
            self.`sdpMid` = `sdpMid`
            self.`sdpMlineIndex` = `sdpMlineIndex`
            self.`usernameFragment` = `usernameFragment`
        }
        private enum CodingKeys: String, CodingKey {
            case `candidate` = "candidate"
            case `sdpMid` = "sdpMid"
            case `sdpMlineIndex` = "sdpMLineIndex"
            case `usernameFragment` = "usernameFragment"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `candidate` = try c.decode(String.self, forKey: .`candidate`)
            `sdpMid` = try c.decodeIfPresent(String.self, forKey: .`sdpMid`)
            `sdpMlineIndex` = try c.decodeIfPresent(Int.self, forKey: .`sdpMlineIndex`)
            `usernameFragment` = try c.decodeIfPresent(String.self, forKey: .`usernameFragment`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`candidate`, forKey: .`candidate`)
            try c.encodeIfPresent(`sdpMid`, forKey: .`sdpMid`)
            try c.encodeIfPresent(`sdpMlineIndex`, forKey: .`sdpMlineIndex`)
            try c.encodeIfPresent(`usernameFragment`, forKey: .`usernameFragment`)
        }
    }

    public struct RtcCandidate: Codable, Equatable, Sendable {
        public var `attemptId`: String
        public var `candidate`: RealtimeJSON.Candidate
        public init(`attemptId`: String, `candidate`: RealtimeJSON.Candidate) {
            self.`attemptId` = `attemptId`
            self.`candidate` = `candidate`
        }
        private enum CodingKeys: String, CodingKey {
            case `attemptId` = "attempt_id"
            case `candidate` = "candidate"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `attemptId` = try c.decode(String.self, forKey: .`attemptId`)
            `candidate` = try c.decode(RealtimeJSON.Candidate.self, forKey: .`candidate`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`attemptId`, forKey: .`attemptId`)
            try c.encode(`candidate`, forKey: .`candidate`)
        }
    }

    public struct SessionPermissions: Codable, Equatable, Sendable {
        public var `grants`: [String]
        public init(`grants`: [String] = []) {
            self.`grants` = `grants`
        }
        private enum CodingKeys: String, CodingKey {
            case `grants` = "grants"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `grants` = try c.decodeIfPresent([String].self, forKey: .`grants`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `grants` != [] { try c.encode(`grants`, forKey: .`grants`) }
        }
    }

    public struct SessionRelays: Codable, Equatable, Sendable {
        public var `iceServers`: [RealtimeJSON.IceServer]
        public var `relay`: RealtimeJSON.RelayAccess
        public var `forward`: Bool?
        public init(`iceServers`: [RealtimeJSON.IceServer] = [], `relay`: RealtimeJSON.RelayAccess = RealtimeJSON.RelayAccess(), `forward`: Bool? = nil) {
            self.`iceServers` = `iceServers`
            self.`relay` = `relay`
            self.`forward` = `forward`
        }
        private enum CodingKeys: String, CodingKey {
            case `iceServers` = "ice_servers"
            case `relay` = "relay"
            case `forward` = "forward"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `iceServers` = try c.decodeIfPresent([RealtimeJSON.IceServer].self, forKey: .`iceServers`) ?? []
            `relay` = try c.decodeIfPresent(RealtimeJSON.RelayAccess.self, forKey: .`relay`) ?? RealtimeJSON.RelayAccess()
            `forward` = try c.decodeIfPresent(Bool.self, forKey: .`forward`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            if defaults || `iceServers` != [] { try c.encode(`iceServers`, forKey: .`iceServers`) }
            if defaults || `relay` != RealtimeJSON.RelayAccess() { try c.encode(`relay`, forKey: .`relay`) }
            try c.encodeIfPresent(`forward`, forKey: .`forward`)
        }
    }

    public struct SessionBudget: Codable, Equatable, Sendable {
        public var `budgetKbps`: UInt32
        public init(`budgetKbps`: UInt32) {
            self.`budgetKbps` = `budgetKbps`
        }
        private enum CodingKeys: String, CodingKey {
            case `budgetKbps` = "budget_kbps"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `budgetKbps` = try c.decode(UInt32.self, forKey: .`budgetKbps`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`budgetKbps`, forKey: .`budgetKbps`)
        }
    }

    public struct SessionEnd: Codable, Equatable, Sendable {
        public var `reason`: String
        public init(`reason`: String) {
            self.`reason` = `reason`
        }
        private enum CodingKeys: String, CodingKey {
            case `reason` = "reason"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `reason` = try c.decode(String.self, forKey: .`reason`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`reason`, forKey: .`reason`)
        }
    }

    public struct ServerChanged: Codable, Equatable, Sendable {
        public var `url`: String
        public var `previous`: String
        public var `sha256`: String?
        public init(`url`: String, `previous`: String, `sha256`: String? = nil) {
            self.`url` = `url`
            self.`previous` = `previous`
            self.`sha256` = `sha256`
        }
        private enum CodingKeys: String, CodingKey {
            case `url` = "url"
            case `previous` = "previous"
            case `sha256` = "sha256"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `url` = try c.decode(String.self, forKey: .`url`)
            `previous` = try c.decode(String.self, forKey: .`previous`)
            `sha256` = try c.decodeIfPresent(String.self, forKey: .`sha256`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`url`, forKey: .`url`)
            try c.encode(`previous`, forKey: .`previous`)
            try c.encodeIfPresent(`sha256`, forKey: .`sha256`)
        }
    }

    public struct DeviceChanged: Codable, Equatable, Sendable {
        public var `kind`: RealtimeJSON.DeviceChangeKind
        public var `device`: API.Device
        public var `shared`: Bool
        public init(`kind`: RealtimeJSON.DeviceChangeKind, `device`: API.Device, `shared`: Bool = false) {
            self.`kind` = `kind`
            self.`device` = `device`
            self.`shared` = `shared`
        }
        private enum CodingKeys: String, CodingKey {
            case `kind` = "kind"
            case `device` = "device"
            case `shared` = "shared"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `kind` = try c.decode(RealtimeJSON.DeviceChangeKind.self, forKey: .`kind`)
            `device` = try c.decode(API.Device.self, forKey: .`device`)
            `shared` = try c.decodeIfPresent(Bool.self, forKey: .`shared`) ?? false
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`kind`, forKey: .`kind`)
            try c.encode(`device`, forKey: .`device`)
            if defaults || `shared` != false { try c.encode(`shared`, forKey: .`shared`) }
        }
    }

    public struct FriendChanged: Codable, Equatable, Sendable {
        public var `kind`: RealtimeJSON.FriendChangeKind
        public var `user`: API.UserSummary
        public init(`kind`: RealtimeJSON.FriendChangeKind, `user`: API.UserSummary) {
            self.`kind` = `kind`
            self.`user` = `user`
        }
        private enum CodingKeys: String, CodingKey {
            case `kind` = "kind"
            case `user` = "user"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `kind` = try c.decode(RealtimeJSON.FriendChangeKind.self, forKey: .`kind`)
            `user` = try c.decode(API.UserSummary.self, forKey: .`user`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`kind`, forKey: .`kind`)
            try c.encode(`user`, forKey: .`user`)
        }
    }

    public struct AssistJoinPush: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `controller`: RealtimeJSON.ControllerInfo
        public var `pake`: [String]
        public init(`requestId`: String, `controller`: RealtimeJSON.ControllerInfo, `pake`: [String] = []) {
            self.`requestId` = `requestId`
            self.`controller` = `controller`
            self.`pake` = `pake`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `controller` = "controller"
            case `pake` = "pake"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
            `controller` = try c.decode(RealtimeJSON.ControllerInfo.self, forKey: .`controller`)
            `pake` = try c.decodeIfPresent([String].self, forKey: .`pake`) ?? []
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
            try c.encode(`controller`, forKey: .`controller`)
            if defaults || `pake` != [] { try c.encode(`pake`, forKey: .`pake`) }
        }
    }

    public struct AssistAcceptPush: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `keyConfirm`: String
        public init(`requestId`: String, `keyConfirm`: String = "") {
            self.`requestId` = `requestId`
            self.`keyConfirm` = `keyConfirm`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `keyConfirm` = "key_confirm"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
            `keyConfirm` = try c.decodeIfPresent(String.self, forKey: .`keyConfirm`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
            if defaults || `keyConfirm` != "" { try c.encode(`keyConfirm`, forKey: .`keyConfirm`) }
        }
    }

    public struct AssistCancelled: Codable, Equatable, Sendable {
        public var `requestId`: String
        public init(`requestId`: String) {
            self.`requestId` = `requestId`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
        }
    }

    public struct PowerRequestPush: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `action`: API.PowerAction
        public var `requester`: API.UserSummary
        public var `requesterDevice`: String
        public init(`requestId`: String, `action`: API.PowerAction, `requester`: API.UserSummary = API.UserSummary(), `requesterDevice`: String = "") {
            self.`requestId` = `requestId`
            self.`action` = `action`
            self.`requester` = `requester`
            self.`requesterDevice` = `requesterDevice`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `action` = "action"
            case `requester` = "requester"
            case `requesterDevice` = "requester_device"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
            `action` = try c.decode(API.PowerAction.self, forKey: .`action`)
            `requester` = try c.decodeIfPresent(API.UserSummary.self, forKey: .`requester`) ?? API.UserSummary()
            `requesterDevice` = try c.decodeIfPresent(String.self, forKey: .`requesterDevice`) ?? ""
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
            try c.encode(`action`, forKey: .`action`)
            if defaults || `requester` != API.UserSummary() { try c.encode(`requester`, forKey: .`requester`) }
            if defaults || `requesterDevice` != "" { try c.encode(`requesterDevice`, forKey: .`requesterDevice`) }
        }
    }

    public struct WolWake: Codable, Equatable, Sendable {
        public var `requestId`: String
        public var `target`: API.WolTarget
        public init(`requestId`: String, `target`: API.WolTarget) {
            self.`requestId` = `requestId`
            self.`target` = `target`
        }
        private enum CodingKeys: String, CodingKey {
            case `requestId` = "request_id"
            case `target` = "target"
        }
        public init(from decoder: Swift.Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            `requestId` = try c.decode(String.self, forKey: .`requestId`)
            `target` = try c.decode(API.WolTarget.self, forKey: .`target`)
        }
        public func encode(to encoder: Swift.Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            let defaults = encoder.userInfo[.farwingEncodeDefaults] as? Bool == true
            try c.encode(`requestId`, forKey: .`requestId`)
            try c.encode(`target`, forKey: .`target`)
        }
    }
}
