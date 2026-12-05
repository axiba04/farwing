// Ported from android/core-protocol/.../fpp/TransferMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct TransferChunk: ProtoMessage {
        public var `stream`: UInt32
        public var `kind`: Int32
        public var `offset`: UInt64
        public var `data`: Foundation.Data
        public var `last`: Bool
        public var `entry`: UInt32
        public init(`stream`: UInt32 = 0, `kind`: Int32 = 0, `offset`: UInt64 = 0, `data`: Foundation.Data = Foundation.Data(), `last`: Bool = false, `entry`: UInt32 = 0) {
            self.`stream` = `stream`
            self.`kind` = `kind`
            self.`offset` = `offset`
            self.`data` = `data`
            self.`last` = `last`
            self.`entry` = `entry`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `stream`)
            writer.int32(2, `kind`)
            writer.uint64(3, `offset`)
            writer.bytes(4, `data`)
            writer.bool(5, `last`)
            writer.uint32(6, `entry`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`stream`: try fields.uint32(1) ?? 0,
                `kind`: try fields.int32(2) ?? 0,
                `offset`: try fields.uint64(3) ?? 0,
                `data`: try fields.bytes(4) ?? Foundation.Data(),
                `last`: try fields.bool(5) ?? false,
                `entry`: try fields.uint32(6) ?? 0)
        }
    }

    struct FlowControl: ProtoMessage {
        public var `channel`: Int32
        public var `stream`: UInt32
        public var `credit`: UInt64
        public var `kind`: Int32
        public init(`channel`: Int32 = 0, `stream`: UInt32 = 0, `credit`: UInt64 = 0, `kind`: Int32 = 0) {
            self.`channel` = `channel`
            self.`stream` = `stream`
            self.`credit` = `credit`
            self.`kind` = `kind`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `channel`)
            writer.uint32(2, `stream`)
            writer.uint64(3, `credit`)
            writer.int32(4, `kind`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`channel`: try fields.int32(1) ?? 0,
                `stream`: try fields.uint32(2) ?? 0,
                `credit`: try fields.uint64(3) ?? 0,
                `kind`: try fields.int32(4) ?? 0)
        }
    }

}
