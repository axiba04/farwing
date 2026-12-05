// Ported from android/core-protocol/.../fpp/HostEventMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct HostEvent: ProtoMessage {
        public var `kind`: Int32
        public var `actor`: String
        public init(`kind`: Int32 = 0, `actor`: String = "") {
            self.`kind` = `kind`
            self.`actor` = `actor`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `kind`)
            writer.string(3, `actor`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`kind`: try fields.int32(1) ?? 0,
                `actor`: try fields.string(3) ?? "")
        }
    }

    struct Permissions: ProtoMessage {
        public var `grants`: [String]
        public init(`grants`: [String] = []) {
            self.`grants` = `grants`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `grants` { writer.string(1, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`grants`: try fields.strings(1))
        }
    }

}
