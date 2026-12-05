// Ported from android/core-protocol/.../fpp/AudioMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct AudioMessage: ProtoMessage {
        public var `body`: Fpp.AudioBody?
        public init(`body`: Fpp.AudioBody? = nil) {
            self.`body` = `body`
        }
        public func write(to writer: inout ProtoWriter) {
            `body`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`body`: try Fpp.AudioBody.read(fields))
        }
    }

    struct AudioState: ProtoMessage {
        public var `revision`: UInt64
        public var `kbps`: UInt32
        public var `effectiveBps`: UInt32
        public init(`revision`: UInt64 = 0, `kbps`: UInt32 = 0, `effectiveBps`: UInt32 = 0) {
            self.`revision` = `revision`
            self.`kbps` = `kbps`
            self.`effectiveBps` = `effectiveBps`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `revision`)
            writer.uint32(2, `kbps`)
            writer.uint32(3, `effectiveBps`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`revision`: try fields.uint64(1) ?? 0,
                `kbps`: try fields.uint32(2) ?? 0,
                `effectiveBps`: try fields.uint32(3) ?? 0)
        }
    }

    struct AudioRequest: ProtoMessage {
        public var `kbps`: UInt32
        public init(`kbps`: UInt32 = 0) {
            self.`kbps` = `kbps`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `kbps`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`kbps`: try fields.uint32(1) ?? 0)
        }
    }

    enum AudioBody: ProtoMessage {
        case `state`(Fpp.AudioState)
        case `request`(Fpp.AudioRequest)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`state`(let value): writer.message(1, value)
            case .`request`(let value): writer.message(2, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing AudioBody variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2]
            switch fields.lastOf(tags) {
            case 1: return .`state`(try Fpp.AudioState.decode(fields.message(1, oneof: tags)!))
            case 2: return .`request`(try Fpp.AudioRequest.decode(fields.message(2, oneof: tags)!))
            default: return nil
            }
        }
    }

}
