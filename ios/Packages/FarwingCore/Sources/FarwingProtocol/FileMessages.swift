// Ported from android/core-protocol/.../fpp/FileMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct FileMessage: ProtoMessage {
        public var `body`: Fpp.FileBody?
        public init(`body`: Fpp.FileBody? = nil) {
            self.`body` = `body`
        }
        public func write(to writer: inout ProtoWriter) {
            `body`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`body`: try Fpp.FileBody.read(fields))
        }
    }

    struct ListDirectory: ProtoMessage {
        public var `path`: String
        public init(`path`: String = "") {
            self.`path` = `path`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "")
        }
    }

    struct FileEntry: ProtoMessage {
        public var `name`: String
        public var `kind`: Int32
        public var `size`: UInt64
        public var `mtimeNs`: UInt64
        public var `hidden`: Bool
        public var `path`: String
        public var `icon`: String
        public init(`name`: String = "", `kind`: Int32 = 0, `size`: UInt64 = 0, `mtimeNs`: UInt64 = 0, `hidden`: Bool = false, `path`: String = "", `icon`: String = "") {
            self.`name` = `name`
            self.`kind` = `kind`
            self.`size` = `size`
            self.`mtimeNs` = `mtimeNs`
            self.`hidden` = `hidden`
            self.`path` = `path`
            self.`icon` = `icon`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `name`)
            writer.int32(2, `kind`)
            writer.uint64(3, `size`)
            writer.uint64(4, `mtimeNs`)
            writer.bool(5, `hidden`)
            writer.string(6, `path`)
            writer.string(7, `icon`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`name`: try fields.string(1) ?? "",
                `kind`: try fields.int32(2) ?? 0,
                `size`: try fields.uint64(3) ?? 0,
                `mtimeNs`: try fields.uint64(4) ?? 0,
                `hidden`: try fields.bool(5) ?? false,
                `path`: try fields.string(6) ?? "",
                `icon`: try fields.string(7) ?? "")
        }
    }

    struct Listing: ProtoMessage {
        public var `path`: String
        public var `entries`: [Fpp.FileEntry]
        public init(`path`: String = "", `entries`: [Fpp.FileEntry] = []) {
            self.`path` = `path`
            self.`entries` = `entries`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
            for value in `entries` { writer.message(2, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "",
                `entries`: try fields.messages(2).map(Fpp.FileEntry.decode))
        }
    }

    struct MakeDir: ProtoMessage {
        public var `parent`: String
        public var `name`: String
        public init(`parent`: String = "", `name`: String = "") {
            self.`parent` = `parent`
            self.`name` = `name`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `parent`)
            writer.string(2, `name`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`parent`: try fields.string(1) ?? "",
                `name`: try fields.string(2) ?? "")
        }
    }

    struct Rename: ProtoMessage {
        public var `path`: String
        public var `name`: String
        public init(`path`: String = "", `name`: String = "") {
            self.`path` = `path`
            self.`name` = `name`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
            writer.string(2, `name`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "",
                `name`: try fields.string(2) ?? "")
        }
    }

    struct Remove: ProtoMessage {
        public var `path`: String
        public var `recursive`: Bool
        public init(`path`: String = "", `recursive`: Bool = false) {
            self.`path` = `path`
            self.`recursive` = `recursive`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
            writer.bool(2, `recursive`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "",
                `recursive`: try fields.bool(2) ?? false)
        }
    }

    struct Done: ProtoMessage {
        public var `path`: String
        public init(`path`: String = "") {
            self.`path` = `path`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "")
        }
    }

    struct Exists: ProtoMessage {
        public var `dir`: String
        public var `names`: [String]
        public init(`dir`: String = "", `names`: [String] = []) {
            self.`dir` = `dir`
            self.`names` = `names`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `dir`)
            for value in `names` { writer.string(2, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`dir`: try fields.string(1) ?? "",
                `names`: try fields.strings(2))
        }
    }

    struct Existing: ProtoMessage {
        public var `present`: [String]
        public var `writing`: [String]
        public init(`present`: [String] = [], `writing`: [String] = []) {
            self.`present` = `present`
            self.`writing` = `writing`
        }
        public func write(to writer: inout ProtoWriter) {
            for value in `present` { writer.string(1, value, present: true) }
            for value in `writing` { writer.string(2, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`present`: try fields.strings(1),
                `writing`: try fields.strings(2))
        }
    }

    struct FileItem: ProtoMessage {
        public var `path`: String
        public var `size`: UInt64
        public var `mtimeNs`: UInt64
        public var `dir`: Bool
        public init(`path`: String = "", `size`: UInt64 = 0, `mtimeNs`: UInt64 = 0, `dir`: Bool = false) {
            self.`path` = `path`
            self.`size` = `size`
            self.`mtimeNs` = `mtimeNs`
            self.`dir` = `dir`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.string(1, `path`)
            writer.uint64(2, `size`)
            writer.uint64(3, `mtimeNs`)
            writer.bool(4, `dir`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`path`: try fields.string(1) ?? "",
                `size`: try fields.uint64(2) ?? 0,
                `mtimeNs`: try fields.uint64(3) ?? 0,
                `dir`: try fields.bool(4) ?? false)
        }
    }

    struct Upload: ProtoMessage {
        public var `transfer`: UInt32
        public var `dir`: String
        public var `folder`: String
        public var `items`: [Fpp.FileItem]
        public var `conflict`: Int32
        public var `key`: String
        public init(`transfer`: UInt32 = 0, `dir`: String = "", `folder`: String = "", `items`: [Fpp.FileItem] = [], `conflict`: Int32 = 0, `key`: String = "") {
            self.`transfer` = `transfer`
            self.`dir` = `dir`
            self.`folder` = `folder`
            self.`items` = `items`
            self.`conflict` = `conflict`
            self.`key` = `key`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            writer.string(2, `dir`)
            writer.string(3, `folder`)
            for value in `items` { writer.message(4, value) }
            writer.int32(5, `conflict`)
            writer.string(6, `key`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `dir`: try fields.string(2) ?? "",
                `folder`: try fields.string(3) ?? "",
                `items`: try fields.messages(4).map(Fpp.FileItem.decode),
                `conflict`: try fields.int32(5) ?? 0,
                `key`: try fields.string(6) ?? "")
        }
    }

    struct ItemPlan: ProtoMessage {
        public var `offset`: UInt64
        public var `tailSha256`: Foundation.Data
        public var `skip`: Bool
        public init(`offset`: UInt64 = 0, `tailSha256`: Foundation.Data = Foundation.Data(), `skip`: Bool = false) {
            self.`offset` = `offset`
            self.`tailSha256` = `tailSha256`
            self.`skip` = `skip`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `offset`)
            writer.bytes(2, `tailSha256`)
            writer.bool(3, `skip`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offset`: try fields.uint64(1) ?? 0,
                `tailSha256`: try fields.bytes(2) ?? Foundation.Data(),
                `skip`: try fields.bool(3) ?? false)
        }
    }

    struct Plan: ProtoMessage {
        public var `transfer`: UInt32
        public var `items`: [Fpp.ItemPlan]
        public init(`transfer`: UInt32 = 0, `items`: [Fpp.ItemPlan] = []) {
            self.`transfer` = `transfer`
            self.`items` = `items`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            for value in `items` { writer.message(2, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `items`: try fields.messages(2).map(Fpp.ItemPlan.decode))
        }
    }

    struct UploadStart: ProtoMessage {
        public var `transfer`: UInt32
        public var `offsets`: [UInt64]
        public init(`transfer`: UInt32 = 0, `offsets`: [UInt64] = []) {
            self.`transfer` = `transfer`
            self.`offsets` = `offsets`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            writer.packedUInt64(2, `offsets`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `offsets`: try fields.packedUInt64(2))
        }
    }

    struct Download: ProtoMessage {
        public var `transfer`: UInt32
        public var `paths`: [String]
        public var `key`: String
        public init(`transfer`: UInt32 = 0, `paths`: [String] = [], `key`: String = "") {
            self.`transfer` = `transfer`
            self.`paths` = `paths`
            self.`key` = `key`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            for value in `paths` { writer.string(2, value, present: true) }
            writer.string(3, `key`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `paths`: try fields.strings(2),
                `key`: try fields.string(3) ?? "")
        }
    }

    struct Manifest: ProtoMessage {
        public var `transfer`: UInt32
        public var `folder`: String
        public var `items`: [Fpp.FileItem]
        public init(`transfer`: UInt32 = 0, `folder`: String = "", `items`: [Fpp.FileItem] = []) {
            self.`transfer` = `transfer`
            self.`folder` = `folder`
            self.`items` = `items`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            writer.string(2, `folder`)
            for value in `items` { writer.message(3, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `folder`: try fields.string(2) ?? "",
                `items`: try fields.messages(3).map(Fpp.FileItem.decode))
        }
    }

    struct DownloadStart: ProtoMessage {
        public var `transfer`: UInt32
        public var `items`: [Fpp.ItemPlan]
        public init(`transfer`: UInt32 = 0, `items`: [Fpp.ItemPlan] = []) {
            self.`transfer` = `transfer`
            self.`items` = `items`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            for value in `items` { writer.message(2, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `items`: try fields.messages(2).map(Fpp.ItemPlan.decode))
        }
    }

    struct Accepted: ProtoMessage {
        public var `offsets`: [UInt64]
        public init(`offsets`: [UInt64] = []) {
            self.`offsets` = `offsets`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.packedUInt64(1, `offsets`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`offsets`: try fields.packedUInt64(1))
        }
    }

    struct FileCancel: ProtoMessage {
        public var `transfer`: UInt32
        public var `key`: String
        public var `discard`: Bool
        public init(`transfer`: UInt32 = 0, `key`: String = "", `discard`: Bool = false) {
            self.`transfer` = `transfer`
            self.`key` = `key`
            self.`discard` = `discard`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            writer.string(2, `key`)
            writer.bool(3, `discard`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `key`: try fields.string(2) ?? "",
                `discard`: try fields.bool(3) ?? false)
        }
    }

    struct ItemDone: ProtoMessage {
        public var `transfer`: UInt32
        public var `entry`: UInt32
        public var `error`: String
        public init(`transfer`: UInt32 = 0, `entry`: UInt32 = 0, `error`: String = "") {
            self.`transfer` = `transfer`
            self.`entry` = `entry`
            self.`error` = `error`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `transfer`)
            writer.uint32(2, `entry`)
            writer.string(3, `error`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`transfer`: try fields.uint32(1) ?? 0,
                `entry`: try fields.uint32(2) ?? 0,
                `error`: try fields.string(3) ?? "")
        }
    }

    enum FileBody: ProtoMessage {
        case `list`(Fpp.ListDirectory)
        case `makeDir`(Fpp.MakeDir)
        case `rename`(Fpp.Rename)
        case `remove`(Fpp.Remove)
        case `exists`(Fpp.Exists)
        case `upload`(Fpp.Upload)
        case `uploadStart`(Fpp.UploadStart)
        case `download`(Fpp.Download)
        case `downloadStart`(Fpp.DownloadStart)
        case `cancel`(Fpp.FileCancel)
        case `listing`(Fpp.Listing)
        case `done`(Fpp.Done)
        case `existing`(Fpp.Existing)
        case `plan`(Fpp.Plan)
        case `manifest`(Fpp.Manifest)
        case `accepted`(Fpp.Accepted)
        case `itemDone`(Fpp.ItemDone)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`list`(let value): writer.message(1, value)
            case .`makeDir`(let value): writer.message(2, value)
            case .`rename`(let value): writer.message(3, value)
            case .`remove`(let value): writer.message(4, value)
            case .`exists`(let value): writer.message(5, value)
            case .`upload`(let value): writer.message(6, value)
            case .`uploadStart`(let value): writer.message(7, value)
            case .`download`(let value): writer.message(8, value)
            case .`downloadStart`(let value): writer.message(9, value)
            case .`cancel`(let value): writer.message(10, value)
            case .`listing`(let value): writer.message(20, value)
            case .`done`(let value): writer.message(21, value)
            case .`existing`(let value): writer.message(22, value)
            case .`plan`(let value): writer.message(23, value)
            case .`manifest`(let value): writer.message(24, value)
            case .`accepted`(let value): writer.message(25, value)
            case .`itemDone`(let value): writer.message(30, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing FileBody variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 20, 21, 22, 23, 24, 25, 30]
            switch fields.lastOf(tags) {
            case 1: return .`list`(try Fpp.ListDirectory.decode(fields.message(1, oneof: tags)!))
            case 2: return .`makeDir`(try Fpp.MakeDir.decode(fields.message(2, oneof: tags)!))
            case 3: return .`rename`(try Fpp.Rename.decode(fields.message(3, oneof: tags)!))
            case 4: return .`remove`(try Fpp.Remove.decode(fields.message(4, oneof: tags)!))
            case 5: return .`exists`(try Fpp.Exists.decode(fields.message(5, oneof: tags)!))
            case 6: return .`upload`(try Fpp.Upload.decode(fields.message(6, oneof: tags)!))
            case 7: return .`uploadStart`(try Fpp.UploadStart.decode(fields.message(7, oneof: tags)!))
            case 8: return .`download`(try Fpp.Download.decode(fields.message(8, oneof: tags)!))
            case 9: return .`downloadStart`(try Fpp.DownloadStart.decode(fields.message(9, oneof: tags)!))
            case 10: return .`cancel`(try Fpp.FileCancel.decode(fields.message(10, oneof: tags)!))
            case 20: return .`listing`(try Fpp.Listing.decode(fields.message(20, oneof: tags)!))
            case 21: return .`done`(try Fpp.Done.decode(fields.message(21, oneof: tags)!))
            case 22: return .`existing`(try Fpp.Existing.decode(fields.message(22, oneof: tags)!))
            case 23: return .`plan`(try Fpp.Plan.decode(fields.message(23, oneof: tags)!))
            case 24: return .`manifest`(try Fpp.Manifest.decode(fields.message(24, oneof: tags)!))
            case 25: return .`accepted`(try Fpp.Accepted.decode(fields.message(25, oneof: tags)!))
            case 30: return .`itemDone`(try Fpp.ItemDone.decode(fields.message(30, oneof: tags)!))
            default: return nil
            }
        }
    }

}
