// Ported from android/core-protocol/.../fpp/TurnMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct TurnRequest: ProtoMessage {
        public var `take`: Bool
        public var `automatic`: Bool
        public var `ask`: Bool
        public init(`take`: Bool = false, `automatic`: Bool = false, `ask`: Bool = false) {
            self.`take` = `take`
            self.`automatic` = `automatic`
            self.`ask` = `ask`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.bool(1, `take`)
            writer.bool(2, `automatic`)
            writer.bool(3, `ask`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`take`: try fields.bool(1) ?? false,
                `automatic`: try fields.bool(2) ?? false,
                `ask`: try fields.bool(3) ?? false)
        }
    }

}
