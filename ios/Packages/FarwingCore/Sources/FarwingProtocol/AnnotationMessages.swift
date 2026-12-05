// Ported from android/core-protocol/.../fpp/AnnotationMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct AnnotationMessage: ProtoMessage {
        public var `op`: Fpp.AnnotationOp?
        public init(`op`: Fpp.AnnotationOp? = nil) {
            self.`op` = `op`
        }
        public func write(to writer: inout ProtoWriter) {
            `op`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`op`: try Fpp.AnnotationOp.read(fields))
        }
    }

    struct Stroke: ProtoMessage {
        public var `id`: UInt32
        public var `screen`: Int32
        public var `points`: [Fpp.AnnotationPoint]
        public var `width`: Float
        public var `color`: UInt32
        public init(`id`: UInt32 = 0, `screen`: Int32 = 0, `points`: [Fpp.AnnotationPoint] = [], `width`: Float = 0, `color`: UInt32 = 0) {
            self.`id` = `id`
            self.`screen` = `screen`
            self.`points` = `points`
            self.`width` = `width`
            self.`color` = `color`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `id`)
            writer.int32(2, `screen`)
            for value in `points` { writer.message(3, value) }
            writer.float(4, `width`)
            writer.fixed32(5, `color`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint32(1) ?? 0,
                `screen`: try fields.int32(2) ?? 0,
                `points`: try fields.messages(3).map(Fpp.AnnotationPoint.decode),
                `width`: try fields.float(4) ?? 0,
                `color`: try fields.fixed32(5) ?? 0)
        }
    }

    struct AnnotationPoint: ProtoMessage {
        public var `x`: Float
        public var `y`: Float
        public init(`x`: Float = 0, `y`: Float = 0) {
            self.`x` = `x`
            self.`y` = `y`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.float(1, `x`)
            writer.float(2, `y`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`x`: try fields.float(1) ?? 0,
                `y`: try fields.float(2) ?? 0)
        }
    }

    struct StrokeId: ProtoMessage {
        public var `id`: UInt32
        public var `screen`: Int32
        public init(`id`: UInt32 = 0, `screen`: Int32 = 0) {
            self.`id` = `id`
            self.`screen` = `screen`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `id`)
            writer.int32(2, `screen`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint32(1) ?? 0,
                `screen`: try fields.int32(2) ?? 0)
        }
    }

    struct Board: ProtoMessage {
        public var `screen`: Int32
        public var `color`: UInt32?
        public init(`screen`: Int32 = 0, `color`: UInt32? = nil) {
            self.`screen` = `screen`
            self.`color` = `color`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `screen`)
            if let value = `color` { writer.fixed32(2, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screen`: try fields.int32(1) ?? 0,
                `color`: try fields.fixed32(2))
        }
    }

    struct Strokes: ProtoMessage {
        public var `strokes`: [Fpp.Stroke]
        public init(`strokes`: [Fpp.Stroke] = []) {
            self.`strokes` = `strokes`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `strokes` { writer.message(1, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`strokes`: try fields.messages(1).map(Fpp.Stroke.decode))
        }
    }

    struct Reset: ProtoMessage {
        public init() {
        }
        public func write(to writer: inout ProtoWriter) {
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            _ = try ProtoFields(data)
            return Self()
        }
    }

    enum AnnotationOp: ProtoMessage {
        case `show`(Bool)
        case `draw`(Fpp.Stroke)
        case `put`(Fpp.Stroke)
        case `erase`(Fpp.StrokeId)
        case `clear`(Bool)
        case `board`(Fpp.Board)
        case `restore`(Fpp.Strokes)
        case `reset`(Fpp.Reset)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`show`(let value): writer.bool(1, value, present: true)
            case .`draw`(let value): writer.message(2, value)
            case .`put`(let value): writer.message(3, value)
            case .`erase`(let value): writer.message(4, value)
            case .`clear`(let value): writer.bool(5, value, present: true)
            case .`board`(let value): writer.message(6, value)
            case .`restore`(let value): writer.message(7, value)
            case .`reset`(let value): writer.message(8, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing AnnotationOp variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 6, 7, 8]
            switch fields.lastOf(tags) {
            case 1: return .`show`(try fields.bool(1)!)
            case 2: return .`draw`(try Fpp.Stroke.decode(fields.message(2, oneof: tags)!))
            case 3: return .`put`(try Fpp.Stroke.decode(fields.message(3, oneof: tags)!))
            case 4: return .`erase`(try Fpp.StrokeId.decode(fields.message(4, oneof: tags)!))
            case 5: return .`clear`(try fields.bool(5)!)
            case 6: return .`board`(try Fpp.Board.decode(fields.message(6, oneof: tags)!))
            case 7: return .`restore`(try Fpp.Strokes.decode(fields.message(7, oneof: tags)!))
            case 8: return .`reset`(try Fpp.Reset.decode(fields.message(8, oneof: tags)!))
            default: return nil
            }
        }
    }

}
