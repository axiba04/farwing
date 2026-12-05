// Ported from android/core-protocol/.../fpp/DragMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct DragMessage: ProtoMessage {
        public var `token`: UInt64
        public var `drag`: UInt64
        public var `sequence`: UInt64
        public var `payload`: Fpp.DragPayload?
        public init(`token`: UInt64 = 0, `drag`: UInt64 = 0, `sequence`: UInt64 = 0, `payload`: Fpp.DragPayload? = nil) {
            self.`token` = `token`
            self.`drag` = `drag`
            self.`sequence` = `sequence`
            self.`payload` = `payload`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `token`)
            writer.uint64(2, `drag`)
            writer.uint64(3, `sequence`)
            `payload`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`token`: try fields.uint64(1) ?? 0,
                `drag`: try fields.uint64(2) ?? 0,
                `sequence`: try fields.uint64(3) ?? 0,
                `payload`: try Fpp.DragPayload.read(fields))
        }
    }

    struct DragImage: ProtoMessage {
        public var `width`: UInt32
        public var `height`: UInt32
        public var `pixels`: Foundation.Data
        public init(`width`: UInt32 = 0, `height`: UInt32 = 0, `pixels`: Foundation.Data = Foundation.Data()) {
            self.`width` = `width`
            self.`height` = `height`
            self.`pixels` = `pixels`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `width`)
            writer.uint32(2, `height`)
            writer.bytes(3, `pixels`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`width`: try fields.uint32(1) ?? 0,
                `height`: try fields.uint32(2) ?? 0,
                `pixels`: try fields.bytes(3) ?? Foundation.Data())
        }
    }

    struct DragPoint: ProtoMessage {
        public var `screen`: Int32
        public var `x`: Double
        public var `y`: Double
        public init(`screen`: Int32 = 0, `x`: Double = 0.0, `y`: Double = 0.0) {
            self.`screen` = `screen`
            self.`x` = `x`
            self.`y` = `y`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `screen`)
            writer.double(2, `x`)
            writer.double(3, `y`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screen`: try fields.int32(1) ?? 0,
                `x`: try fields.double(2) ?? 0.0,
                `y`: try fields.double(3) ?? 0.0)
        }
    }

    struct Begin: ProtoMessage {
        public var `point`: Fpp.DragPoint?
        public var `reverse`: Bool
        public var `preserve`: Bool
        public init(`point`: Fpp.DragPoint? = nil, `reverse`: Bool = false, `preserve`: Bool = false) {
            self.`point` = `point`
            self.`reverse` = `reverse`
            self.`preserve` = `preserve`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `point` { writer.message(1, value) }
            writer.bool(2, `reverse`)
            writer.bool(3, `preserve`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`point`: try fields.message(1).map(Fpp.DragPoint.decode),
                `reverse`: try fields.bool(2) ?? false,
                `preserve`: try fields.bool(3) ?? false)
        }
    }

    struct Feedback: ProtoMessage {
        public var `ready`: Bool
        public var `effect`: UInt32
        public init(`ready`: Bool = false, `effect`: UInt32 = 0) {
            self.`ready` = `ready`
            self.`effect` = `effect`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.bool(1, `ready`)
            writer.uint32(2, `effect`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`ready`: try fields.bool(1) ?? false,
                `effect`: try fields.uint32(2) ?? 0)
        }
    }

    struct Finished: ProtoMessage {
        public var `stage`: UInt32
        public var `reason`: String
        public var `bytesRead`: UInt64
        public init(`stage`: UInt32 = 0, `reason`: String = "", `bytesRead`: UInt64 = 0) {
            self.`stage` = `stage`
            self.`reason` = `reason`
            self.`bytesRead` = `bytesRead`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `stage`)
            writer.string(2, `reason`)
            writer.uint64(3, `bytesRead`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`stage`: try fields.uint32(1) ?? 0,
                `reason`: try fields.string(2) ?? "",
                `bytesRead`: try fields.uint64(3) ?? 0)
        }
    }

    enum DragPayload: ProtoMessage {
        case `hello`(UInt32)
        case `helloAck`(UInt32)
        case `begin`(Fpp.Begin)
        case `position`(Fpp.DragPoint)
        case `commit`(Fpp.DragPoint)
        case `cancel`(Bool)
        case `feedback`(Fpp.Feedback)
        case `finished`(Fpp.Finished)
        case `probe`(Fpp.DragPoint)
        case `progress`(UInt64)
        case `sourceReleased`(Bool)
        case `available`(Bool)
        case `image`(Fpp.DragImage)
        case `resume`(Fpp.DragPoint)
        case `resumed`(Bool)
        case `handoffDone`(Bool)
        case `files`(Foundation.Data)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`hello`(let value): writer.uint32(4, value, present: true)
            case .`helloAck`(let value): writer.uint32(5, value, present: true)
            case .`begin`(let value): writer.message(6, value)
            case .`position`(let value): writer.message(7, value)
            case .`commit`(let value): writer.message(8, value)
            case .`cancel`(let value): writer.bool(9, value, present: true)
            case .`feedback`(let value): writer.message(11, value)
            case .`finished`(let value): writer.message(12, value)
            case .`probe`(let value): writer.message(13, value)
            case .`progress`(let value): writer.uint64(14, value, present: true)
            case .`sourceReleased`(let value): writer.bool(15, value, present: true)
            case .`available`(let value): writer.bool(16, value, present: true)
            case .`image`(let value): writer.message(20, value)
            case .`resume`(let value): writer.message(21, value)
            case .`resumed`(let value): writer.bool(22, value, present: true)
            case .`handoffDone`(let value): writer.bool(23, value, present: true)
            case .`files`(let value): writer.bytes(24, value, present: true)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing DragPayload variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 20, 21, 22, 23, 24]
            switch fields.lastOf(tags) {
            case 4: return .`hello`(try fields.uint32(4)!)
            case 5: return .`helloAck`(try fields.uint32(5)!)
            case 6: return .`begin`(try Fpp.Begin.decode(fields.message(6, oneof: tags)!))
            case 7: return .`position`(try Fpp.DragPoint.decode(fields.message(7, oneof: tags)!))
            case 8: return .`commit`(try Fpp.DragPoint.decode(fields.message(8, oneof: tags)!))
            case 9: return .`cancel`(try fields.bool(9)!)
            case 11: return .`feedback`(try Fpp.Feedback.decode(fields.message(11, oneof: tags)!))
            case 12: return .`finished`(try Fpp.Finished.decode(fields.message(12, oneof: tags)!))
            case 13: return .`probe`(try Fpp.DragPoint.decode(fields.message(13, oneof: tags)!))
            case 14: return .`progress`(try fields.uint64(14)!)
            case 15: return .`sourceReleased`(try fields.bool(15)!)
            case 16: return .`available`(try fields.bool(16)!)
            case 20: return .`image`(try Fpp.DragImage.decode(fields.message(20, oneof: tags)!))
            case 21: return .`resume`(try Fpp.DragPoint.decode(fields.message(21, oneof: tags)!))
            case 22: return .`resumed`(try fields.bool(22)!)
            case 23: return .`handoffDone`(try fields.bool(23)!)
            case 24: return .`files`(try fields.bytes(24)!)
            default: return nil
            }
        }
    }

}
