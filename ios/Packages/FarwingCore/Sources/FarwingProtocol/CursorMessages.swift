// Ported from android/core-protocol/.../fpp/CursorMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct CursorMessage: ProtoMessage {
        public var `shape`: Fpp.CursorShape?
        public var `participants`: [Fpp.ParticipantPointer]
        public var `pointers`: Bool
        public init(`shape`: Fpp.CursorShape? = nil, `participants`: [Fpp.ParticipantPointer] = [], `pointers`: Bool = false) {
            self.`shape` = `shape`
            self.`participants` = `participants`
            self.`pointers` = `pointers`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `shape` { writer.message(1, value) }
            for value in `participants` { writer.message(2, value) }
            writer.bool(3, `pointers`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`shape`: try fields.message(1).map(Fpp.CursorShape.decode),
                `participants`: try fields.messages(2).map(Fpp.ParticipantPointer.decode),
                `pointers`: try fields.bool(3) ?? false)
        }
    }

    struct CursorShape: ProtoMessage {
        public var `posX`: Int32
        public var `posY`: Int32
        public var `width`: Int32
        public var `height`: Int32
        public var `byteValue`: Foundation.Data
        public var `cursorType`: Int32
        public var `coordinateXScale`: Double
        public var `coordinateYScale`: Double
        public var `screenId`: Int32
        public init(`posX`: Int32 = 0, `posY`: Int32 = 0, `width`: Int32 = 0, `height`: Int32 = 0, `byteValue`: Foundation.Data = Foundation.Data(), `cursorType`: Int32 = 0, `coordinateXScale`: Double = 0.0, `coordinateYScale`: Double = 0.0, `screenId`: Int32 = 0) {
            self.`posX` = `posX`
            self.`posY` = `posY`
            self.`width` = `width`
            self.`height` = `height`
            self.`byteValue` = `byteValue`
            self.`cursorType` = `cursorType`
            self.`coordinateXScale` = `coordinateXScale`
            self.`coordinateYScale` = `coordinateYScale`
            self.`screenId` = `screenId`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `posX`)
            writer.int32(2, `posY`)
            writer.int32(3, `width`)
            writer.int32(4, `height`)
            writer.bytes(5, `byteValue`)
            writer.int32(6, `cursorType`)
            writer.double(7, `coordinateXScale`)
            writer.double(8, `coordinateYScale`)
            writer.int32(9, `screenId`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`posX`: try fields.int32(1) ?? 0,
                `posY`: try fields.int32(2) ?? 0,
                `width`: try fields.int32(3) ?? 0,
                `height`: try fields.int32(4) ?? 0,
                `byteValue`: try fields.bytes(5) ?? Foundation.Data(),
                `cursorType`: try fields.int32(6) ?? 0,
                `coordinateXScale`: try fields.double(7) ?? 0.0,
                `coordinateYScale`: try fields.double(8) ?? 0.0,
                `screenId`: try fields.int32(9) ?? 0)
        }
    }

}
