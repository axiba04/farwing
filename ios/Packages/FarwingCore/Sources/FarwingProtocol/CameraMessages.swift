// Ported from android/core-protocol/.../fpp/CameraMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct Cameras: ProtoMessage {
        public var `cameras`: [Fpp.CameraInfo]
        public init(`cameras`: [Fpp.CameraInfo] = []) {
            self.`cameras` = `cameras`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `cameras` { writer.message(1, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`cameras`: try fields.messages(1).map(Fpp.CameraInfo.decode))
        }
    }

    struct CameraInfo: ProtoMessage {
        public var `id`: Int32
        public var `name`: String
        public var `unavailable`: String
        public var `modes`: [Fpp.CameraMode]
        public var `owner`: Fpp.CameraParams?
        public var `custom`: Fpp.CameraParams?
        public var `running`: Fpp.CameraParams?
        public var `chosenBy`: String
        public var `controls`: [Fpp.CameraControl]
        public init(`id`: Int32 = 0, `name`: String = "", `unavailable`: String = "", `modes`: [Fpp.CameraMode] = [], `owner`: Fpp.CameraParams? = nil, `custom`: Fpp.CameraParams? = nil, `running`: Fpp.CameraParams? = nil, `chosenBy`: String = "", `controls`: [Fpp.CameraControl] = []) {
            self.`id` = `id`
            self.`name` = `name`
            self.`unavailable` = `unavailable`
            self.`modes` = `modes`
            self.`owner` = `owner`
            self.`custom` = `custom`
            self.`running` = `running`
            self.`chosenBy` = `chosenBy`
            self.`controls` = `controls`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `id`)
            writer.string(2, `name`)
            writer.string(3, `unavailable`)
            for value in `modes` { writer.message(4, value) }
            if let value = `owner` { writer.message(5, value) }
            if let value = `custom` { writer.message(6, value) }
            if let value = `running` { writer.message(7, value) }
            writer.string(8, `chosenBy`)
            for value in `controls` { writer.message(9, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.int32(1) ?? 0,
                `name`: try fields.string(2) ?? "",
                `unavailable`: try fields.string(3) ?? "",
                `modes`: try fields.messages(4).map(Fpp.CameraMode.decode),
                `owner`: try fields.message(5).map(Fpp.CameraParams.decode),
                `custom`: try fields.message(6).map(Fpp.CameraParams.decode),
                `running`: try fields.message(7).map(Fpp.CameraParams.decode),
                `chosenBy`: try fields.string(8) ?? "",
                `controls`: try fields.messages(9).map(Fpp.CameraControl.decode))
        }
    }

    struct CameraMode: ProtoMessage {
        public var `width`: UInt32
        public var `height`: UInt32
        public var `fpsNumerator`: UInt32
        public var `fpsDenominator`: UInt32
        public var `format`: Int32
        public init(`width`: UInt32 = 0, `height`: UInt32 = 0, `fpsNumerator`: UInt32 = 0, `fpsDenominator`: UInt32 = 0, `format`: Int32 = 0) {
            self.`width` = `width`
            self.`height` = `height`
            self.`fpsNumerator` = `fpsNumerator`
            self.`fpsDenominator` = `fpsDenominator`
            self.`format` = `format`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `width`)
            writer.uint32(2, `height`)
            writer.uint32(3, `fpsNumerator`)
            writer.uint32(4, `fpsDenominator`)
            writer.int32(5, `format`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`width`: try fields.uint32(1) ?? 0,
                `height`: try fields.uint32(2) ?? 0,
                `fpsNumerator`: try fields.uint32(3) ?? 0,
                `fpsDenominator`: try fields.uint32(4) ?? 0,
                `format`: try fields.int32(5) ?? 0)
        }
    }

    struct CameraParams: ProtoMessage {
        public var `mode`: Fpp.CameraMode?
        public var `matrix`: UInt32
        public var `range`: UInt32
        public var `bitrateKbps`: UInt32
        public var `mirror`: Bool
        public var `quarterTurns`: UInt32
        public init(`mode`: Fpp.CameraMode? = nil, `matrix`: UInt32 = 0, `range`: UInt32 = 0, `bitrateKbps`: UInt32 = 0, `mirror`: Bool = false, `quarterTurns`: UInt32 = 0) {
            self.`mode` = `mode`
            self.`matrix` = `matrix`
            self.`range` = `range`
            self.`bitrateKbps` = `bitrateKbps`
            self.`mirror` = `mirror`
            self.`quarterTurns` = `quarterTurns`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `mode` { writer.message(1, value) }
            writer.uint32(2, `matrix`)
            writer.uint32(3, `range`)
            writer.uint32(4, `bitrateKbps`)
            writer.bool(5, `mirror`)
            writer.uint32(6, `quarterTurns`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`mode`: try fields.message(1).map(Fpp.CameraMode.decode),
                `matrix`: try fields.uint32(2) ?? 0,
                `range`: try fields.uint32(3) ?? 0,
                `bitrateKbps`: try fields.uint32(4) ?? 0,
                `mirror`: try fields.bool(5) ?? false,
                `quarterTurns`: try fields.uint32(6) ?? 0)
        }
    }

    struct CameraControl: ProtoMessage {
        public var `control`: Int32
        public var `minimum`: Int32
        public var `maximum`: Int32
        public var `step`: Int32
        public var `default`: Int32
        public var `value`: Int32
        public var `canAuto`: Bool
        public var `auto`: Bool
        public init(`control`: Int32 = 0, `minimum`: Int32 = 0, `maximum`: Int32 = 0, `step`: Int32 = 0, `default`: Int32 = 0, `value`: Int32 = 0, `canAuto`: Bool = false, `auto`: Bool = false) {
            self.`control` = `control`
            self.`minimum` = `minimum`
            self.`maximum` = `maximum`
            self.`step` = `step`
            self.`default` = `default`
            self.`value` = `value`
            self.`canAuto` = `canAuto`
            self.`auto` = `auto`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `control`)
            writer.sint32(2, `minimum`)
            writer.sint32(3, `maximum`)
            writer.sint32(4, `step`)
            writer.sint32(5, `default`)
            writer.sint32(6, `value`)
            writer.bool(7, `canAuto`)
            writer.bool(8, `auto`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`control`: try fields.int32(1) ?? 0,
                `minimum`: try fields.sint32(2) ?? 0,
                `maximum`: try fields.sint32(3) ?? 0,
                `step`: try fields.sint32(4) ?? 0,
                `default`: try fields.sint32(5) ?? 0,
                `value`: try fields.sint32(6) ?? 0,
                `canAuto`: try fields.bool(7) ?? false,
                `auto`: try fields.bool(8) ?? false)
        }
    }

    struct ListenControl: ProtoMessage {
        public var `start`: Bool
        public init(`start`: Bool = false) {
            self.`start` = `start`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.bool(1, `start`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`start`: try fields.bool(1) ?? false)
        }
    }

    struct CameraRequest: ProtoMessage {
        public var `op`: Fpp.CameraOp?
        public init(`op`: Fpp.CameraOp? = nil) {
            self.`op` = `op`
        }
        public func write(to writer: inout ProtoWriter) {
            `op`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`op`: try Fpp.CameraOp.read(fields))
        }
    }

    struct SetCameraParams: ProtoMessage {
        public var `camera`: Int32
        public var `params`: Fpp.CameraParams?
        public init(`camera`: Int32 = 0, `params`: Fpp.CameraParams? = nil) {
            self.`camera` = `camera`
            self.`params` = `params`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `camera`)
            if let value = `params` { writer.message(2, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`camera`: try fields.int32(1) ?? 0,
                `params`: try fields.message(2).map(Fpp.CameraParams.decode))
        }
    }

    struct CameraAdjust: ProtoMessage {
        public var `camera`: Int32
        public var `control`: Int32
        public var `value`: Int32
        public var `auto`: Bool
        public init(`camera`: Int32 = 0, `control`: Int32 = 0, `value`: Int32 = 0, `auto`: Bool = false) {
            self.`camera` = `camera`
            self.`control` = `control`
            self.`value` = `value`
            self.`auto` = `auto`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `camera`)
            writer.int32(2, `control`)
            writer.sint32(3, `value`)
            writer.bool(4, `auto`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`camera`: try fields.int32(1) ?? 0,
                `control`: try fields.int32(2) ?? 0,
                `value`: try fields.sint32(3) ?? 0,
                `auto`: try fields.bool(4) ?? false)
        }
    }

    enum CameraOp: ProtoMessage {
        case `params`(Fpp.SetCameraParams)
        case `reset`(Int32)
        case `adjust`(Fpp.CameraAdjust)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`params`(let value): writer.message(1, value)
            case .`reset`(let value): writer.int32(2, value, present: true)
            case .`adjust`(let value): writer.message(3, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing CameraOp variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3]
            switch fields.lastOf(tags) {
            case 1: return .`params`(try Fpp.SetCameraParams.decode(fields.message(1, oneof: tags)!))
            case 2: return .`reset`(try fields.int32(2)!)
            case 3: return .`adjust`(try Fpp.CameraAdjust.decode(fields.message(3, oneof: tags)!))
            default: return nil
            }
        }
    }

    enum CameraFormat: Int32, CaseIterable, Sendable {
        case `nv12` = 0
        case `yuy2` = 1
        case `mjpeg` = 2
        case `h264` = 3
    }

    enum CameraControlKind: Int32, CaseIterable, Sendable {
        case `brightness` = 0
        case `contrast` = 1
        case `hue` = 2
        case `saturation` = 3
        case `sharpness` = 4
        case `gamma` = 5
        case `whiteBalance` = 6
        case `backlightCompensation` = 7
        case `gain` = 8
        case `powerLineFrequency` = 9
        case `exposure` = 10
        case `focus` = 11
        case `zoom` = 12
    }

}
