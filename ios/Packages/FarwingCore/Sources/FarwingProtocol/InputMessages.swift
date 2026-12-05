// Ported from android/core-protocol/.../fpp/InputMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct InputMessage: ProtoMessage {
        public var `kind`: Fpp.InputKind?
        public init(`kind`: Fpp.InputKind? = nil) {
            self.`kind` = `kind`
        }
        public func write(to writer: inout ProtoWriter) {
            `kind`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`kind`: try Fpp.InputKind.read(fields))
        }
    }

    struct Text: ProtoMessage {
        public var `value`: String
        public init(`value`: String = "") {
            self.`value` = `value`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `value`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`value`: try fields.string(1) ?? "")
        }
    }

    struct TextControl: ProtoMessage {
        public var `kind`: Int32
        public var `count`: UInt32
        public init(`kind`: Int32 = 0, `count`: UInt32 = 0) {
            self.`kind` = `kind`
            self.`count` = `count`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `kind`)
            writer.uint32(2, `count`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`kind`: try fields.int32(1) ?? 0,
                `count`: try fields.uint32(2) ?? 0)
        }
    }

    struct Key: ProtoMessage {
        public var `usage`: UInt32
        public var `down`: Bool
        public var `repeat`: Bool
        public init(`usage`: UInt32 = 0, `down`: Bool = false, `repeat`: Bool = false) {
            self.`usage` = `usage`
            self.`down` = `down`
            self.`repeat` = `repeat`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `usage`)
            writer.bool(2, `down`)
            writer.bool(3, `repeat`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`usage`: try fields.uint32(1) ?? 0,
                `down`: try fields.bool(2) ?? false,
                `repeat`: try fields.bool(3) ?? false)
        }
    }

    struct LockState: ProtoMessage {
        public var `caps`: Bool
        public var `num`: Bool
        public var `scroll`: Bool
        public var `seq`: UInt32
        public init(`caps`: Bool = false, `num`: Bool = false, `scroll`: Bool = false, `seq`: UInt32 = 0) {
            self.`caps` = `caps`
            self.`num` = `num`
            self.`scroll` = `scroll`
            self.`seq` = `seq`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.bool(1, `caps`)
            writer.bool(2, `num`)
            writer.bool(3, `scroll`)
            writer.uint32(4, `seq`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`caps`: try fields.bool(1) ?? false,
                `num`: try fields.bool(2) ?? false,
                `scroll`: try fields.bool(3) ?? false,
                `seq`: try fields.uint32(4) ?? 0)
        }
    }

    struct MouseAbsolute: ProtoMessage {
        public var `screenId`: Int32?
        public var `x`: Double
        public var `y`: Double
        public init(`screenId`: Int32? = nil, `x`: Double = 0.0, `y`: Double = 0.0) {
            self.`screenId` = `screenId`
            self.`x` = `x`
            self.`y` = `y`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `screenId` { writer.int32(1, value, present: true) }
            writer.double(2, `x`)
            writer.double(3, `y`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screenId`: try fields.int32(1),
                `x`: try fields.double(2) ?? 0.0,
                `y`: try fields.double(3) ?? 0.0)
        }
    }

    struct MouseRelative: ProtoMessage {
        public var `dx`: Int32
        public var `dy`: Int32
        public init(`dx`: Int32 = 0, `dy`: Int32 = 0) {
            self.`dx` = `dx`
            self.`dy` = `dy`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.sint32(1, `dx`)
            writer.sint32(2, `dy`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`dx`: try fields.sint32(1) ?? 0,
                `dy`: try fields.sint32(2) ?? 0)
        }
    }

    struct MouseButton: ProtoMessage {
        public var `button`: UInt32
        public var `down`: Bool
        public init(`button`: UInt32 = 0, `down`: Bool = false) {
            self.`button` = `button`
            self.`down` = `down`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `button`)
            writer.bool(2, `down`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`button`: try fields.uint32(1) ?? 0,
                `down`: try fields.bool(2) ?? false)
        }
    }

    struct MouseWheel: ProtoMessage {
        public var `dx`: Int32
        public var `dy`: Int32
        public init(`dx`: Int32 = 0, `dy`: Int32 = 0) {
            self.`dx` = `dx`
            self.`dy` = `dy`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.sint32(1, `dx`)
            writer.sint32(2, `dy`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`dx`: try fields.sint32(1) ?? 0,
                `dy`: try fields.sint32(2) ?? 0)
        }
    }

    struct Heartbeat: ProtoMessage {
        public init() {
        }
        public func write(to writer: inout ProtoWriter) {
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            _ = try ProtoFields(data)
            return Self()
        }
    }

    enum InputKind: ProtoMessage {
        case `key`(Fpp.Key)
        case `lockState`(Fpp.LockState)
        case `mouseAbsolute`(Fpp.MouseAbsolute)
        case `mouseRelative`(Fpp.MouseRelative)
        case `mouseButton`(Fpp.MouseButton)
        case `mouseWheel`(Fpp.MouseWheel)
        case `systemCommand`(Int32)
        case `heartbeat`(Fpp.Heartbeat)
        case `text`(Fpp.Text)
        case `textControl`(Fpp.TextControl)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`key`(let value): writer.message(1, value)
            case .`lockState`(let value): writer.message(2, value)
            case .`mouseAbsolute`(let value): writer.message(3, value)
            case .`mouseRelative`(let value): writer.message(4, value)
            case .`mouseButton`(let value): writer.message(5, value)
            case .`mouseWheel`(let value): writer.message(6, value)
            case .`systemCommand`(let value): writer.int32(7, value, present: true)
            case .`heartbeat`(let value): writer.message(8, value)
            case .`text`(let value): writer.message(9, value)
            case .`textControl`(let value): writer.message(10, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing InputKind variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
            switch fields.lastOf(tags) {
            case 1: return .`key`(try Fpp.Key.decode(fields.message(1, oneof: tags)!))
            case 2: return .`lockState`(try Fpp.LockState.decode(fields.message(2, oneof: tags)!))
            case 3: return .`mouseAbsolute`(try Fpp.MouseAbsolute.decode(fields.message(3, oneof: tags)!))
            case 4: return .`mouseRelative`(try Fpp.MouseRelative.decode(fields.message(4, oneof: tags)!))
            case 5: return .`mouseButton`(try Fpp.MouseButton.decode(fields.message(5, oneof: tags)!))
            case 6: return .`mouseWheel`(try Fpp.MouseWheel.decode(fields.message(6, oneof: tags)!))
            case 7: return .`systemCommand`(try fields.int32(7)!)
            case 8: return .`heartbeat`(try Fpp.Heartbeat.decode(fields.message(8, oneof: tags)!))
            case 9: return .`text`(try Fpp.Text.decode(fields.message(9, oneof: tags)!))
            case 10: return .`textControl`(try Fpp.TextControl.decode(fields.message(10, oneof: tags)!))
            default: return nil
            }
        }
    }

    enum TextControlKind: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `backspace` = 1
        case `forwardDelete` = 2
        case `enter` = 3
    }

    enum SystemCommand: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `sas` = 1
        case `lock` = 2
        case `taskManager` = 3
        case `showDesktop` = 4
        case `taskView` = 5
    }

}
