// Ported from android/core-protocol/.../fpp/MicrophoneMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct PolicyRequest: ProtoMessage {
        public var `enabled`: Bool
        public init(`enabled`: Bool = false) {
            self.`enabled` = `enabled`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.bool(1, `enabled`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`enabled`: try fields.bool(1) ?? false)
        }
    }

}
