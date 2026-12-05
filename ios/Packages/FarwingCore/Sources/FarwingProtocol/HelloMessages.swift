// Ported from android/core-protocol/.../fpp/HelloMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct PeerProfile: ProtoMessage {
        public var `color`: UInt32
        public init(`color`: UInt32 = 0) {
            self.`color` = `color`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(2, `color`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`color`: try fields.uint32(2) ?? 0)
        }
    }

    struct Hello: ProtoMessage {
        public var `protocolVersion`: UInt32
        public var `minProtocolVersion`: UInt32
        public var `clientVersion`: String
        public var `features`: [String: UInt32]
        public var `profile`: Fpp.PeerProfile?
        public init(`protocolVersion`: UInt32 = 0, `minProtocolVersion`: UInt32 = 0, `clientVersion`: String = "", `features`: [String: UInt32] = [:], `profile`: Fpp.PeerProfile? = nil) {
            self.`protocolVersion` = `protocolVersion`
            self.`minProtocolVersion` = `minProtocolVersion`
            self.`clientVersion` = `clientVersion`
            self.`features` = `features`
            self.`profile` = `profile`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `protocolVersion`)
            writer.uint32(2, `minProtocolVersion`)
            writer.string(4, `clientVersion`)
            for key in `features`.keys.sorted() { var entry = ProtoWriter(); entry.string(1, key); entry.uint32(2, `features`[key]!); writer.bytes(5, entry.finish(), present: true) }
            if let value = `profile` { writer.message(8, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`protocolVersion`: try fields.uint32(1) ?? 0,
                `minProtocolVersion`: try fields.uint32(2) ?? 0,
                `clientVersion`: try fields.string(4) ?? "",
                `features`: try decodeFeatureMap(fields.messages(5)),
                `profile`: try fields.message(8).map(Fpp.PeerProfile.decode))
        }
    }

    struct PeerError: ProtoMessage {
        public var `code`: String
        public var `reason`: String
        public init(`code`: String = "", `reason`: String = "") {
            self.`code` = `code`
            self.`reason` = `reason`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `code`)
            writer.string(2, `reason`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`code`: try fields.string(1) ?? "",
                `reason`: try fields.string(2) ?? "")
        }
    }

    enum PeerRole: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `controller` = 1
        case `host` = 2
    }

}

private func decodeFeatureMap(_ entries: [Foundation.Data]) throws -> [String: UInt32] {
    var result: [String: UInt32] = [:]
    for bytes in entries { let entry = try ProtoFields(bytes); result[try entry.string(1) ?? ""] = try entry.uint32(2) ?? 0 }
    return result
}
