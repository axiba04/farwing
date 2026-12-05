// Ported from android/core-protocol/.../fpp/ParticipantsMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct Pointer: ProtoMessage {
        public var `seq`: UInt32
        public var `screenId`: Int32
        public var `x`: Float
        public var `y`: Float
        public var `visible`: Bool
        public var `click`: Fpp.Click?
        public init(`seq`: UInt32 = 0, `screenId`: Int32 = 0, `x`: Float = 0, `y`: Float = 0, `visible`: Bool = false, `click`: Fpp.Click? = nil) {
            self.`seq` = `seq`
            self.`screenId` = `screenId`
            self.`x` = `x`
            self.`y` = `y`
            self.`visible` = `visible`
            self.`click` = `click`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `seq`)
            writer.int32(2, `screenId`)
            writer.float(3, `x`)
            writer.float(4, `y`)
            writer.bool(5, `visible`)
            if let value = `click` { writer.message(6, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`seq`: try fields.uint32(1) ?? 0,
                `screenId`: try fields.int32(2) ?? 0,
                `x`: try fields.float(3) ?? 0,
                `y`: try fields.float(4) ?? 0,
                `visible`: try fields.bool(5) ?? false,
                `click`: try fields.message(6).map(Fpp.Click.decode))
        }
    }

    struct Click: ProtoMessage {
        public var `button`: Int32
        public var `phase`: Int32
        public init(`button`: Int32 = 0, `phase`: Int32 = 0) {
            self.`button` = `button`
            self.`phase` = `phase`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `button`)
            writer.int32(2, `phase`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`button`: try fields.int32(1) ?? 0,
                `phase`: try fields.int32(2) ?? 0)
        }
    }

    struct Participant: ProtoMessage {
        public var `id`: UInt64
        public var `nickname`: String
        public var `deviceName`: String
        public var `relation`: String
        public var `color`: UInt32
        public var `control`: Bool
        public var `you`: Bool
        public var `joinedMs`: Int64
        public var `listening`: Bool
        public init(`id`: UInt64 = 0, `nickname`: String = "", `deviceName`: String = "", `relation`: String = "", `color`: UInt32 = 0, `control`: Bool = false, `you`: Bool = false, `joinedMs`: Int64 = 0, `listening`: Bool = false) {
            self.`id` = `id`
            self.`nickname` = `nickname`
            self.`deviceName` = `deviceName`
            self.`relation` = `relation`
            self.`color` = `color`
            self.`control` = `control`
            self.`you` = `you`
            self.`joinedMs` = `joinedMs`
            self.`listening` = `listening`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `id`)
            writer.string(2, `nickname`)
            writer.string(3, `deviceName`)
            writer.string(4, `relation`)
            writer.fixed32(5, `color`)
            writer.bool(6, `control`)
            writer.bool(7, `you`)
            writer.int64(8, `joinedMs`)
            writer.bool(9, `listening`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint64(1) ?? 0,
                `nickname`: try fields.string(2) ?? "",
                `deviceName`: try fields.string(3) ?? "",
                `relation`: try fields.string(4) ?? "",
                `color`: try fields.fixed32(5) ?? 0,
                `control`: try fields.bool(6) ?? false,
                `you`: try fields.bool(7) ?? false,
                `joinedMs`: try fields.int64(8) ?? 0,
                `listening`: try fields.bool(9) ?? false)
        }
    }

    struct Participants: ProtoMessage {
        public var `participants`: [Fpp.Participant]
        public var `controlling`: UInt64
        public init(`participants`: [Fpp.Participant] = [], `controlling`: UInt64 = 0) {
            self.`participants` = `participants`
            self.`controlling` = `controlling`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `participants` { writer.message(1, value) }
            writer.uint64(2, `controlling`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`participants`: try fields.messages(1).map(Fpp.Participant.decode),
                `controlling`: try fields.uint64(2) ?? 0)
        }
    }

    struct ParticipantPointer: ProtoMessage {
        public var `id`: UInt64
        public var `screenId`: Int32
        public var `x`: Float
        public var `y`: Float
        public var `visible`: Bool
        public var `idleMs`: UInt32
        public var `click`: Fpp.Click?
        public var `clickSeq`: UInt32
        public init(`id`: UInt64 = 0, `screenId`: Int32 = 0, `x`: Float = 0, `y`: Float = 0, `visible`: Bool = false, `idleMs`: UInt32 = 0, `click`: Fpp.Click? = nil, `clickSeq`: UInt32 = 0) {
            self.`id` = `id`
            self.`screenId` = `screenId`
            self.`x` = `x`
            self.`y` = `y`
            self.`visible` = `visible`
            self.`idleMs` = `idleMs`
            self.`click` = `click`
            self.`clickSeq` = `clickSeq`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `id`)
            writer.int32(2, `screenId`)
            writer.float(3, `x`)
            writer.float(4, `y`)
            writer.bool(5, `visible`)
            writer.uint32(6, `idleMs`)
            if let value = `click` { writer.message(7, value) }
            writer.uint32(8, `clickSeq`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint64(1) ?? 0,
                `screenId`: try fields.int32(2) ?? 0,
                `x`: try fields.float(3) ?? 0,
                `y`: try fields.float(4) ?? 0,
                `visible`: try fields.bool(5) ?? false,
                `idleMs`: try fields.uint32(6) ?? 0,
                `click`: try fields.message(7).map(Fpp.Click.decode),
                `clickSeq`: try fields.uint32(8) ?? 0)
        }
    }

}
