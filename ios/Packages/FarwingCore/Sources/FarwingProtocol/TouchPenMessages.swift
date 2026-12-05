// Ported from android/core-protocol/.../fpp/TouchPenMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct Touch: ProtoMessage {
        public var `screenId`: Int32?
        public var `contacts`: [Fpp.Contact]
        public var `timeUs`: UInt32
        public init(`screenId`: Int32? = nil, `contacts`: [Fpp.Contact] = [], `timeUs`: UInt32 = 0) {
            self.`screenId` = `screenId`
            self.`contacts` = `contacts`
            self.`timeUs` = `timeUs`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `screenId` { writer.int32(1, value, present: true) }
            for value in `contacts` { writer.message(2, value) }
            writer.uint32(3, `timeUs`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screenId`: try fields.int32(1),
                `contacts`: try fields.messages(2).map(Fpp.Contact.decode),
                `timeUs`: try fields.uint32(3) ?? 0)
        }
    }

    struct Contact: ProtoMessage {
        public var `id`: UInt32
        public var `phase`: Int32
        public var `x`: Float
        public var `y`: Float
        public var `pressure`: Float
        public var `width`: Float
        public var `height`: Float
        public var `orientation`: UInt32
        public init(`id`: UInt32 = 0, `phase`: Int32 = 0, `x`: Float = 0, `y`: Float = 0, `pressure`: Float = 0, `width`: Float = 0, `height`: Float = 0, `orientation`: UInt32 = 0) {
            self.`id` = `id`
            self.`phase` = `phase`
            self.`x` = `x`
            self.`y` = `y`
            self.`pressure` = `pressure`
            self.`width` = `width`
            self.`height` = `height`
            self.`orientation` = `orientation`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `id`)
            writer.int32(2, `phase`)
            writer.float(3, `x`)
            writer.float(4, `y`)
            writer.float(5, `pressure`)
            writer.float(6, `width`)
            writer.float(7, `height`)
            writer.uint32(8, `orientation`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint32(1) ?? 0,
                `phase`: try fields.int32(2) ?? 0,
                `x`: try fields.float(3) ?? 0,
                `y`: try fields.float(4) ?? 0,
                `pressure`: try fields.float(5) ?? 0,
                `width`: try fields.float(6) ?? 0,
                `height`: try fields.float(7) ?? 0,
                `orientation`: try fields.uint32(8) ?? 0)
        }
    }

    struct Pen: ProtoMessage {
        public var `screenId`: Int32?
        public var `samples`: [Fpp.PenSample]
        public var `timeUs`: UInt32
        public init(`screenId`: Int32? = nil, `samples`: [Fpp.PenSample] = [], `timeUs`: UInt32 = 0) {
            self.`screenId` = `screenId`
            self.`samples` = `samples`
            self.`timeUs` = `timeUs`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `screenId` { writer.int32(1, value, present: true) }
            for value in `samples` { writer.message(2, value) }
            writer.uint32(3, `timeUs`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screenId`: try fields.int32(1),
                `samples`: try fields.messages(2).map(Fpp.PenSample.decode),
                `timeUs`: try fields.uint32(3) ?? 0)
        }
    }

    struct PenSample: ProtoMessage {
        public var `phase`: Int32
        public var `x`: Float
        public var `y`: Float
        public var `pressure`: Float
        public var `tiltX`: Int32
        public var `tiltY`: Int32
        public var `twist`: UInt32
        public var `buttons`: UInt32
        public var `ageUs`: UInt32
        public init(`phase`: Int32 = 0, `x`: Float = 0, `y`: Float = 0, `pressure`: Float = 0, `tiltX`: Int32 = 0, `tiltY`: Int32 = 0, `twist`: UInt32 = 0, `buttons`: UInt32 = 0, `ageUs`: UInt32 = 0) {
            self.`phase` = `phase`
            self.`x` = `x`
            self.`y` = `y`
            self.`pressure` = `pressure`
            self.`tiltX` = `tiltX`
            self.`tiltY` = `tiltY`
            self.`twist` = `twist`
            self.`buttons` = `buttons`
            self.`ageUs` = `ageUs`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `phase`)
            writer.float(2, `x`)
            writer.float(3, `y`)
            writer.float(4, `pressure`)
            writer.sint32(5, `tiltX`)
            writer.sint32(6, `tiltY`)
            writer.uint32(7, `twist`)
            writer.uint32(8, `buttons`)
            writer.uint32(9, `ageUs`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`phase`: try fields.int32(1) ?? 0,
                `x`: try fields.float(2) ?? 0,
                `y`: try fields.float(3) ?? 0,
                `pressure`: try fields.float(4) ?? 0,
                `tiltX`: try fields.sint32(5) ?? 0,
                `tiltY`: try fields.sint32(6) ?? 0,
                `twist`: try fields.uint32(7) ?? 0,
                `buttons`: try fields.uint32(8) ?? 0,
                `ageUs`: try fields.uint32(9) ?? 0)
        }
    }

    enum TouchPhase: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `down` = 1
        case `move` = 2
        case `up` = 3
        case `cancel` = 4
    }

    enum PenPhase: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `hover` = 1
        case `down` = 2
        case `move` = 3
        case `up` = 4
        case `leave` = 5
        case `cancel` = 6
    }

}
