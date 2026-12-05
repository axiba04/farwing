// Ported from android/core-protocol/.../fpp/ClipboardMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct ClipboardFormat: ProtoMessage {
        public var `id`: UInt32
        public var `name`: String
        public init(`id`: UInt32 = 0, `name`: String = "") {
            self.`id` = `id`
            self.`name` = `name`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `id`)
            writer.string(2, `name`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.uint32(1) ?? 0,
                `name`: try fields.string(2) ?? "")
        }
    }

    struct ClipboardFileItem: ProtoMessage {
        public var `path`: String
        public var `attributes`: UInt32
        public var `mtime`: UInt64
        public var `size`: UInt64
        public init(`path`: String = "", `attributes`: UInt32 = 0, `mtime`: UInt64 = 0, `size`: UInt64 = 0) {
            self.`path` = `path`
            self.`attributes` = `attributes`
            self.`mtime` = `mtime`
            self.`size` = `size`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
            writer.uint32(2, `attributes`)
            writer.uint64(3, `mtime`)
            writer.uint64(4, `size`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "",
                `attributes`: try fields.uint32(2) ?? 0,
                `mtime`: try fields.uint64(3) ?? 0,
                `size`: try fields.uint64(4) ?? 0)
        }
    }

    struct Offer: ProtoMessage {
        public var `offer`: UInt32
        public var `formats`: [Fpp.ClipboardFormat]
        public init(`offer`: UInt32 = 0, `formats`: [Fpp.ClipboardFormat] = []) {
            self.`offer` = `offer`
            self.`formats` = `formats`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `offer`)
            for value in `formats` { writer.message(2, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offer`: try fields.uint32(1) ?? 0,
                `formats`: try fields.messages(2).map(Fpp.ClipboardFormat.decode))
        }
    }

    struct Fetch: ProtoMessage {
        public var `offer`: UInt32
        public var `format`: Fpp.ClipboardFormat?
        public var `stream`: UInt32
        public init(`offer`: UInt32 = 0, `format`: Fpp.ClipboardFormat? = nil, `stream`: UInt32 = 0) {
            self.`offer` = `offer`
            self.`format` = `format`
            self.`stream` = `stream`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `offer`)
            if let value = `format` { writer.message(2, value) }
            writer.uint32(3, `stream`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offer`: try fields.uint32(1) ?? 0,
                `format`: try fields.message(2).map(Fpp.ClipboardFormat.decode),
                `stream`: try fields.uint32(3) ?? 0)
        }
    }

    struct Data: ProtoMessage {
        public var `size`: UInt64
        public var `inline`: Foundation.Data
        public init(`size`: UInt64 = 0, `inline`: Foundation.Data = Foundation.Data()) {
            self.`size` = `size`
            self.`inline` = `inline`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `size`)
            writer.bytes(2, `inline`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`size`: try fields.uint64(1) ?? 0,
                `inline`: try fields.bytes(2) ?? Foundation.Data())
        }
    }

    struct ListFiles: ProtoMessage {
        public var `offer`: UInt32
        public init(`offer`: UInt32 = 0) {
            self.`offer` = `offer`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `offer`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offer`: try fields.uint32(1) ?? 0)
        }
    }

    struct Files: ProtoMessage {
        public var `items`: [Fpp.ClipboardFileItem]
        public init(`items`: [Fpp.ClipboardFileItem] = []) {
            self.`items` = `items`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `items` { writer.message(1, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`items`: try fields.messages(1).map(Fpp.ClipboardFileItem.decode))
        }
    }

    struct ReadFile: ProtoMessage {
        public var `offer`: UInt32
        public var `index`: UInt32
        public var `offset`: UInt64
        public var `length`: UInt32
        public var `stream`: UInt32
        public init(`offer`: UInt32 = 0, `index`: UInt32 = 0, `offset`: UInt64 = 0, `length`: UInt32 = 0, `stream`: UInt32 = 0) {
            self.`offer` = `offer`
            self.`index` = `index`
            self.`offset` = `offset`
            self.`length` = `length`
            self.`stream` = `stream`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `offer`)
            writer.uint32(2, `index`)
            writer.uint64(3, `offset`)
            writer.uint32(4, `length`)
            writer.uint32(5, `stream`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offer`: try fields.uint32(1) ?? 0,
                `index`: try fields.uint32(2) ?? 0,
                `offset`: try fields.uint64(3) ?? 0,
                `length`: try fields.uint32(4) ?? 0,
                `stream`: try fields.uint32(5) ?? 0)
        }
    }

    struct Release: ProtoMessage {
        public var `offer`: UInt32
        public init(`offer`: UInt32 = 0) {
            self.`offer` = `offer`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `offer`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offer`: try fields.uint32(1) ?? 0)
        }
    }

    struct Abort: ProtoMessage {
        public var `stream`: UInt32
        public init(`stream`: UInt32 = 0) {
            self.`stream` = `stream`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `stream`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`stream`: try fields.uint32(1) ?? 0)
        }
    }

    struct ClipboardMessage: ProtoMessage {
        public var `body`: Fpp.ClipboardBody?
        public init(`body`: Fpp.ClipboardBody? = nil) {
            self.`body` = `body`
        }
        public func write(to writer: inout ProtoWriter) {
            `body`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`body`: try Fpp.ClipboardBody.read(fields))
        }
    }

    struct Pull: ProtoMessage {
        public init() {
        }
        public func write(to writer: inout ProtoWriter) {
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            _ = try ProtoFields(data)
            return Self()
        }
    }

    enum ClipboardBody: ProtoMessage {
        case `offer`(Fpp.Offer)
        case `fetch`(Fpp.Fetch)
        case `data`(Fpp.Data)
        case `listFiles`(Fpp.ListFiles)
        case `files`(Fpp.Files)
        case `readFile`(Fpp.ReadFile)
        case `release`(Fpp.Release)
        case `abort`(Fpp.Abort)
        case `pull`(Fpp.Pull)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`offer`(let value): writer.message(1, value)
            case .`fetch`(let value): writer.message(2, value)
            case .`data`(let value): writer.message(3, value)
            case .`listFiles`(let value): writer.message(4, value)
            case .`files`(let value): writer.message(5, value)
            case .`readFile`(let value): writer.message(6, value)
            case .`release`(let value): writer.message(7, value)
            case .`abort`(let value): writer.message(8, value)
            case .`pull`(let value): writer.message(9, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing ClipboardBody variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 6, 7, 8, 9]
            switch fields.lastOf(tags) {
            case 1: return .`offer`(try Fpp.Offer.decode(fields.message(1, oneof: tags)!))
            case 2: return .`fetch`(try Fpp.Fetch.decode(fields.message(2, oneof: tags)!))
            case 3: return .`data`(try Fpp.Data.decode(fields.message(3, oneof: tags)!))
            case 4: return .`listFiles`(try Fpp.ListFiles.decode(fields.message(4, oneof: tags)!))
            case 5: return .`files`(try Fpp.Files.decode(fields.message(5, oneof: tags)!))
            case 6: return .`readFile`(try Fpp.ReadFile.decode(fields.message(6, oneof: tags)!))
            case 7: return .`release`(try Fpp.Release.decode(fields.message(7, oneof: tags)!))
            case 8: return .`abort`(try Fpp.Abort.decode(fields.message(8, oneof: tags)!))
            case 9: return .`pull`(try Fpp.Pull.decode(fields.message(9, oneof: tags)!))
            default: return nil
            }
        }
    }

}
