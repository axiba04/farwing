// Ported from android/core-protocol/.../fpp/SessionMessages.kt; regenerate with Tools/generate-wire.mjs.
import Foundation

public extension Fpp {
    struct SessionMessage: ProtoMessage {
        public var `body`: Fpp.SessionBody?
        public init(`body`: Fpp.SessionBody? = nil) {
            self.`body` = `body`
        }
        public func write(to writer: inout ProtoWriter) {
            `body`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`body`: try Fpp.SessionBody.read(fields))
        }
    }

    struct VideoFeedback: ProtoMessage {
        public var `ssrc`: UInt32
        public var `epoch`: UInt32
        public var `decoded`: UInt32
        public var `ltr`: [UInt32]
        public var `recover`: Bool
        public var `request`: UInt32
        public var `rtpTimestamp`: UInt32?
        public init(`ssrc`: UInt32 = 0, `epoch`: UInt32 = 0, `decoded`: UInt32 = 0, `ltr`: [UInt32] = [], `recover`: Bool = false, `request`: UInt32 = 0, `rtpTimestamp`: UInt32? = nil) {
            self.`ssrc` = `ssrc`
            self.`epoch` = `epoch`
            self.`decoded` = `decoded`
            self.`ltr` = `ltr`
            self.`recover` = `recover`
            self.`request` = `request`
            self.`rtpTimestamp` = `rtpTimestamp`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.fixed32(1, `ssrc`)
            writer.uint32(2, `epoch`)
            writer.uint32(3, `decoded`)
            writer.packedUInt32(4, `ltr`)
            writer.bool(5, `recover`)
            writer.uint32(6, `request`)
            if let value = `rtpTimestamp` { writer.fixed32(7, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`ssrc`: try fields.fixed32(1) ?? 0,
                `epoch`: try fields.uint32(2) ?? 0,
                `decoded`: try fields.uint32(3) ?? 0,
                `ltr`: try fields.packedUInt32(4),
                `recover`: try fields.bool(5) ?? false,
                `request`: try fields.uint32(6) ?? 0,
                `rtpTimestamp`: try fields.fixed32(7))
        }
    }

    struct Forward: ProtoMessage {
        public var `generation`: UInt32
        public var `room`: String
        public var `mode`: String
        public var `tracks`: [Fpp.ForwardedTrack]
        public var `session`: String
        public var `key`: Foundation.Data
        public var `keyId`: UInt32
        public var `audio`: String
        public init(`generation`: UInt32 = 0, `room`: String = "", `mode`: String = "", `tracks`: [Fpp.ForwardedTrack] = [], `session`: String = "", `key`: Foundation.Data = Foundation.Data(), `keyId`: UInt32 = 0, `audio`: String = "") {
            self.`generation` = `generation`
            self.`room` = `room`
            self.`mode` = `mode`
            self.`tracks` = `tracks`
            self.`session` = `session`
            self.`key` = `key`
            self.`keyId` = `keyId`
            self.`audio` = `audio`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `generation`)
            writer.string(2, `room`)
            writer.string(3, `mode`)
            for value in `tracks` { writer.message(4, value) }
            writer.string(5, `session`)
            writer.bytes(6, `key`)
            writer.uint32(7, `keyId`)
            writer.string(8, `audio`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`generation`: try fields.uint32(1) ?? 0,
                `room`: try fields.string(2) ?? "",
                `mode`: try fields.string(3) ?? "",
                `tracks`: try fields.messages(4).map(Fpp.ForwardedTrack.decode),
                `session`: try fields.string(5) ?? "",
                `key`: try fields.bytes(6) ?? Foundation.Data(),
                `keyId`: try fields.uint32(7) ?? 0,
                `audio`: try fields.string(8) ?? "")
        }
    }

    struct ForwardedTrack: ProtoMessage {
        public var `index`: UInt32
        public var `track`: String
        public init(`index`: UInt32 = 0, `track`: String = "") {
            self.`index` = `index`
            self.`track` = `track`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `index`)
            writer.string(2, `track`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`index`: try fields.uint32(1) ?? 0,
                `track`: try fields.string(2) ?? "")
        }
    }

    struct ForwardStatus: ProtoMessage {
        public var `generation`: UInt32
        public var `receiving`: Bool
        public var `error`: String
        public init(`generation`: UInt32 = 0, `receiving`: Bool = false, `error`: String = "") {
            self.`generation` = `generation`
            self.`receiving` = `receiving`
            self.`error` = `error`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `generation`)
            writer.bool(2, `receiving`)
            writer.string(3, `error`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`generation`: try fields.uint32(1) ?? 0,
                `receiving`: try fields.bool(2) ?? false,
                `error`: try fields.string(3) ?? "")
        }
    }

    struct CaptureControl: ProtoMessage {
        public var `screenId`: Int32
        public var `start`: Bool
        public var `track`: Int32?
        public init(`screenId`: Int32 = 0, `start`: Bool = false, `track`: Int32? = nil) {
            self.`screenId` = `screenId`
            self.`start` = `start`
            self.`track` = `track`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `screenId`)
            writer.bool(2, `start`)
            if let value = `track` { writer.int32(3, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`screenId`: try fields.int32(1) ?? 0,
                `start`: try fields.bool(2) ?? false,
                `track`: try fields.int32(3))
        }
    }

    struct MicrophoneState: ProtoMessage {
        public var `state`: Int32
        public init(`state`: Int32 = 0) {
            self.`state` = `state`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `state`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`state`: try fields.int32(1) ?? 0)
        }
    }

    struct ClipboardPermission: ProtoMessage {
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

    struct StreamSettings: ProtoMessage {
        public var `quality`: Int32
        public var `bitrateKbps`: UInt32
        public var `fps`: UInt32
        public var `chroma444`: Bool
        public var `hdr`: Bool
        public var `codec`: Int32
        public var `cursor`: Bool
        public var `weakNetwork`: Int32
        public var `cinema`: Bool
        public init(`quality`: Int32 = 0, `bitrateKbps`: UInt32 = 0, `fps`: UInt32 = 0, `chroma444`: Bool = false, `hdr`: Bool = false, `codec`: Int32 = 0, `cursor`: Bool = false, `weakNetwork`: Int32 = 0, `cinema`: Bool = false) {
            self.`quality` = `quality`
            self.`bitrateKbps` = `bitrateKbps`
            self.`fps` = `fps`
            self.`chroma444` = `chroma444`
            self.`hdr` = `hdr`
            self.`codec` = `codec`
            self.`cursor` = `cursor`
            self.`weakNetwork` = `weakNetwork`
            self.`cinema` = `cinema`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `quality`)
            writer.uint32(2, `bitrateKbps`)
            writer.uint32(3, `fps`)
            writer.bool(4, `chroma444`)
            writer.bool(5, `hdr`)
            writer.int32(6, `codec`)
            writer.bool(7, `cursor`)
            writer.int32(8, `weakNetwork`)
            writer.bool(9, `cinema`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`quality`: try fields.int32(1) ?? 0,
                `bitrateKbps`: try fields.uint32(2) ?? 0,
                `fps`: try fields.uint32(3) ?? 0,
                `chroma444`: try fields.bool(4) ?? false,
                `hdr`: try fields.bool(5) ?? false,
                `codec`: try fields.int32(6) ?? 0,
                `cursor`: try fields.bool(7) ?? false,
                `weakNetwork`: try fields.int32(8) ?? 0,
                `cinema`: try fields.bool(9) ?? false)
        }
    }

    struct StreamRequest: ProtoMessage {
        public var `quality`: Int32?
        public var `bitrateKbps`: UInt32?
        public var `fps`: UInt32?
        public var `chroma444`: Bool?
        public var `hdr`: Bool?
        public var `codec`: Int32?
        public var `cursor`: Bool?
        public var `weakNetwork`: Int32?
        public var `cinema`: Bool?
        public init(`quality`: Int32? = nil, `bitrateKbps`: UInt32? = nil, `fps`: UInt32? = nil, `chroma444`: Bool? = nil, `hdr`: Bool? = nil, `codec`: Int32? = nil, `cursor`: Bool? = nil, `weakNetwork`: Int32? = nil, `cinema`: Bool? = nil) {
            self.`quality` = `quality`
            self.`bitrateKbps` = `bitrateKbps`
            self.`fps` = `fps`
            self.`chroma444` = `chroma444`
            self.`hdr` = `hdr`
            self.`codec` = `codec`
            self.`cursor` = `cursor`
            self.`weakNetwork` = `weakNetwork`
            self.`cinema` = `cinema`
        }
        public func write(to writer: inout ProtoWriter) {
            if let value = `quality` { writer.int32(1, value, present: true) }
            if let value = `bitrateKbps` { writer.uint32(2, value, present: true) }
            if let value = `fps` { writer.uint32(3, value, present: true) }
            if let value = `chroma444` { writer.bool(4, value, present: true) }
            if let value = `hdr` { writer.bool(5, value, present: true) }
            if let value = `codec` { writer.int32(6, value, present: true) }
            if let value = `cursor` { writer.bool(7, value, present: true) }
            if let value = `weakNetwork` { writer.int32(8, value, present: true) }
            if let value = `cinema` { writer.bool(9, value, present: true) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`quality`: try fields.int32(1),
                `bitrateKbps`: try fields.uint32(2),
                `fps`: try fields.uint32(3),
                `chroma444`: try fields.bool(4),
                `hdr`: try fields.bool(5),
                `codec`: try fields.int32(6),
                `cursor`: try fields.bool(7),
                `weakNetwork`: try fields.int32(8),
                `cinema`: try fields.bool(9))
        }
    }

    struct StreamState: ProtoMessage {
        public var `revision`: UInt64
        public var `settings`: Fpp.StreamSettings?
        public var `limits`: Fpp.StreamLimits?
        public var `tracks`: [Fpp.TrackState]
        public init(`revision`: UInt64 = 0, `settings`: Fpp.StreamSettings? = nil, `limits`: Fpp.StreamLimits? = nil, `tracks`: [Fpp.TrackState] = []) {
            self.`revision` = `revision`
            self.`settings` = `settings`
            self.`limits` = `limits`
            self.`tracks` = `tracks`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `revision`)
            if let value = `settings` { writer.message(2, value) }
            if let value = `limits` { writer.message(3, value) }
            for value in `tracks` { writer.message(4, value) }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`revision`: try fields.uint64(1) ?? 0,
                `settings`: try fields.message(2).map(Fpp.StreamSettings.decode),
                `limits`: try fields.message(3).map(Fpp.StreamLimits.decode),
                `tracks`: try fields.messages(4).map(Fpp.TrackState.decode))
        }
    }

    struct StreamLimits: ProtoMessage {
        public var `codecs`: [Int32]
        public var `chroma444`: Bool
        public var `hdr`: Bool
        public var `maxQuality`: Int32
        public init(`codecs`: [Int32] = [], `chroma444`: Bool = false, `hdr`: Bool = false, `maxQuality`: Int32 = 0) {
            self.`codecs` = `codecs`
            self.`chroma444` = `chroma444`
            self.`hdr` = `hdr`
            self.`maxQuality` = `maxQuality`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.packedInt32(1, `codecs`)
            writer.bool(2, `chroma444`)
            writer.bool(3, `hdr`)
            writer.int32(4, `maxQuality`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`codecs`: try fields.packedInt32(1),
                `chroma444`: try fields.bool(2) ?? false,
                `hdr`: try fields.bool(3) ?? false,
                `maxQuality`: try fields.int32(4) ?? 0)
        }
    }

    struct TrackState: ProtoMessage {
        public var `track`: UInt32
        public var `screen`: Int32
        public var `codec`: Int32
        public var `chroma444`: Bool
        public var `hdr`: Bool
        public var `bit10`: Bool
        public var `quality`: Int32
        public var `fps`: UInt32
        public var `hardware`: Bool
        public var `encoder`: String
        public var `capture`: String
        public init(`track`: UInt32 = 0, `screen`: Int32 = 0, `codec`: Int32 = 0, `chroma444`: Bool = false, `hdr`: Bool = false, `bit10`: Bool = false, `quality`: Int32 = 0, `fps`: UInt32 = 0, `hardware`: Bool = false, `encoder`: String = "", `capture`: String = "") {
            self.`track` = `track`
            self.`screen` = `screen`
            self.`codec` = `codec`
            self.`chroma444` = `chroma444`
            self.`hdr` = `hdr`
            self.`bit10` = `bit10`
            self.`quality` = `quality`
            self.`fps` = `fps`
            self.`hardware` = `hardware`
            self.`encoder` = `encoder`
            self.`capture` = `capture`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `track`)
            writer.int32(2, `screen`)
            writer.int32(3, `codec`)
            writer.bool(4, `chroma444`)
            writer.bool(5, `hdr`)
            writer.bool(6, `bit10`)
            writer.int32(7, `quality`)
            writer.uint32(10, `fps`)
            writer.bool(11, `hardware`)
            writer.string(12, `encoder`)
            writer.string(13, `capture`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`track`: try fields.uint32(1) ?? 0,
                `screen`: try fields.int32(2) ?? 0,
                `codec`: try fields.int32(3) ?? 0,
                `chroma444`: try fields.bool(4) ?? false,
                `hdr`: try fields.bool(5) ?? false,
                `bit10`: try fields.bool(6) ?? false,
                `quality`: try fields.int32(7) ?? 0,
                `fps`: try fields.uint32(10) ?? 0,
                `hardware`: try fields.bool(11) ?? false,
                `encoder`: try fields.string(12) ?? "",
                `capture`: try fields.string(13) ?? "")
        }
    }

    struct ReceiverStats: ProtoMessage {
        public var `receiveFps`: Float
        public var `decodeFps`: Float
        public var `renderFps`: Float
        public var `decodeDelayMs`: Float
        public var `droppedFrames`: UInt32
        public init(`receiveFps`: Float = 0, `decodeFps`: Float = 0, `renderFps`: Float = 0, `decodeDelayMs`: Float = 0, `droppedFrames`: UInt32 = 0) {
            self.`receiveFps` = `receiveFps`
            self.`decodeFps` = `decodeFps`
            self.`renderFps` = `renderFps`
            self.`decodeDelayMs` = `decodeDelayMs`
            self.`droppedFrames` = `droppedFrames`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.float(1, `receiveFps`)
            writer.float(2, `decodeFps`)
            writer.float(3, `renderFps`)
            writer.float(4, `decodeDelayMs`)
            writer.uint32(5, `droppedFrames`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`receiveFps`: try fields.float(1) ?? 0,
                `decodeFps`: try fields.float(2) ?? 0,
                `renderFps`: try fields.float(3) ?? 0,
                `decodeDelayMs`: try fields.float(4) ?? 0,
                `droppedFrames`: try fields.uint32(5) ?? 0)
        }
    }

    struct Displays: ProtoMessage {
        public var `revision`: UInt64
        public var `displays`: [Fpp.Display]
        public var `active`: Int32
        public init(`revision`: UInt64 = 0, `displays`: [Fpp.Display] = [], `active`: Int32 = 0) {
            self.`revision` = `revision`
            self.`displays` = `displays`
            self.`active` = `active`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint64(1, `revision`)
            for value in `displays` { writer.message(2, value) }
            writer.int32(3, `active`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`revision`: try fields.uint64(1) ?? 0,
                `displays`: try fields.messages(2).map(Fpp.Display.decode),
                `active`: try fields.int32(3) ?? 0)
        }
    }

    struct Display: ProtoMessage {
        public var `id`: Int32
        public var `kind`: Int32
        public var `name`: String
        public var `primary`: Bool
        public var `width`: UInt32
        public var `height`: UInt32
        public var `refreshHz`: UInt32
        public var `hdr`: Bool
        public var `modes`: [Fpp.Size]
        public var `preferred`: Fpp.Size?
        public var `initial`: Fpp.Size?
        public var `scale`: UInt32
        public var `recommendedScale`: UInt32
        public var `scales`: [UInt32]
        public var `track`: Int32
        public var `mirror`: Bool
        public var `quarterTurns`: UInt32
        public init(`id`: Int32 = 0, `kind`: Int32 = 0, `name`: String = "", `primary`: Bool = false, `width`: UInt32 = 0, `height`: UInt32 = 0, `refreshHz`: UInt32 = 0, `hdr`: Bool = false, `modes`: [Fpp.Size] = [], `preferred`: Fpp.Size? = nil, `initial`: Fpp.Size? = nil, `scale`: UInt32 = 0, `recommendedScale`: UInt32 = 0, `scales`: [UInt32] = [], `track`: Int32 = 0, `mirror`: Bool = false, `quarterTurns`: UInt32 = 0) {
            self.`id` = `id`
            self.`kind` = `kind`
            self.`name` = `name`
            self.`primary` = `primary`
            self.`width` = `width`
            self.`height` = `height`
            self.`refreshHz` = `refreshHz`
            self.`hdr` = `hdr`
            self.`modes` = `modes`
            self.`preferred` = `preferred`
            self.`initial` = `initial`
            self.`scale` = `scale`
            self.`recommendedScale` = `recommendedScale`
            self.`scales` = `scales`
            self.`track` = `track`
            self.`mirror` = `mirror`
            self.`quarterTurns` = `quarterTurns`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `id`)
            writer.int32(2, `kind`)
            writer.string(3, `name`)
            writer.bool(4, `primary`)
            writer.uint32(5, `width`)
            writer.uint32(6, `height`)
            writer.uint32(7, `refreshHz`)
            writer.bool(8, `hdr`)
            for value in `modes` { writer.message(9, value) }
            if let value = `preferred` { writer.message(10, value) }
            if let value = `initial` { writer.message(11, value) }
            writer.uint32(12, `scale`)
            writer.uint32(13, `recommendedScale`)
            writer.packedUInt32(14, `scales`)
            writer.int32(15, `track`)
            writer.bool(16, `mirror`)
            writer.uint32(17, `quarterTurns`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.int32(1) ?? 0,
                `kind`: try fields.int32(2) ?? 0,
                `name`: try fields.string(3) ?? "",
                `primary`: try fields.bool(4) ?? false,
                `width`: try fields.uint32(5) ?? 0,
                `height`: try fields.uint32(6) ?? 0,
                `refreshHz`: try fields.uint32(7) ?? 0,
                `hdr`: try fields.bool(8) ?? false,
                `modes`: try fields.messages(9).map(Fpp.Size.decode),
                `preferred`: try fields.message(10).map(Fpp.Size.decode),
                `initial`: try fields.message(11).map(Fpp.Size.decode),
                `scale`: try fields.uint32(12) ?? 0,
                `recommendedScale`: try fields.uint32(13) ?? 0,
                `scales`: try fields.packedUInt32(14),
                `track`: try fields.int32(15) ?? 0,
                `mirror`: try fields.bool(16) ?? false,
                `quarterTurns`: try fields.uint32(17) ?? 0)
        }
    }

    struct Size: ProtoMessage {
        public var `width`: UInt32
        public var `height`: UInt32
        public init(`width`: UInt32 = 0, `height`: UInt32 = 0) {
            self.`width` = `width`
            self.`height` = `height`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `width`)
            writer.uint32(2, `height`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`width`: try fields.uint32(1) ?? 0,
                `height`: try fields.uint32(2) ?? 0)
        }
    }

    struct DisplayRequest: ProtoMessage {
        public var `op`: Fpp.DisplayOp?
        public init(`op`: Fpp.DisplayOp? = nil) {
            self.`op` = `op`
        }
        public func write(to writer: inout ProtoWriter) {
            `op`?.write(to: &writer)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`op`: try Fpp.DisplayOp.read(fields))
        }
    }

    struct SetMode: ProtoMessage {
        public var `id`: Int32
        public var `width`: UInt32
        public var `height`: UInt32
        public init(`id`: Int32 = 0, `width`: UInt32 = 0, `height`: UInt32 = 0) {
            self.`id` = `id`
            self.`width` = `width`
            self.`height` = `height`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `id`)
            writer.uint32(2, `width`)
            writer.uint32(3, `height`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.int32(1) ?? 0,
                `width`: try fields.uint32(2) ?? 0,
                `height`: try fields.uint32(3) ?? 0)
        }
    }

    struct SetScale: ProtoMessage {
        public var `id`: Int32
        public var `scale`: UInt32
        public init(`id`: Int32 = 0, `scale`: UInt32 = 0) {
            self.`id` = `id`
            self.`scale` = `scale`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `id`)
            writer.uint32(2, `scale`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.int32(1) ?? 0,
                `scale`: try fields.uint32(2) ?? 0)
        }
    }

    struct AddVirtual: ProtoMessage {
        public var `width`: UInt32
        public var `height`: UInt32
        public var `scale`: UInt32
        public init(`width`: UInt32 = 0, `height`: UInt32 = 0, `scale`: UInt32 = 0) {
            self.`width` = `width`
            self.`height` = `height`
            self.`scale` = `scale`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.uint32(1, `width`)
            writer.uint32(2, `height`)
            writer.uint32(3, `scale`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`width`: try fields.uint32(1) ?? 0,
                `height`: try fields.uint32(2) ?? 0,
                `scale`: try fields.uint32(3) ?? 0)
        }
    }

    struct RemoveDisplay: ProtoMessage {
        public var `id`: Int32
        public init(`id`: Int32 = 0) {
            self.`id` = `id`
        }
        public func write(to writer: inout ProtoWriter) {
            writer.int32(1, `id`)
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            let fields = try ProtoFields(data)
            return Self(`id`: try fields.int32(1) ?? 0)
        }
    }

    struct ExitExclusive: ProtoMessage {
        public init() {
        }
        public func write(to writer: inout ProtoWriter) {
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            _ = try ProtoFields(data)
            return Self()
        }
    }

    enum SessionBody: ProtoMessage {
        case `displays`(Fpp.Displays)
        case `stream`(Fpp.StreamState)
        case `microphone`(Fpp.MicrophoneState)
        case `clipboardFiles`(Fpp.ClipboardPermission)
        case `capture`(Fpp.CaptureControl)
        case `streamRequest`(Fpp.StreamRequest)
        case `display`(Fpp.DisplayRequest)
        case `microphonePolicy`(Fpp.PolicyRequest)
        case `controlTurn`(Fpp.TurnRequest)
        case `receiverStats`(Fpp.ReceiverStats)
        case `videoFeedback`(Fpp.VideoFeedback)
        case `forward`(Fpp.Forward)
        case `forwardStatus`(Fpp.ForwardStatus)
        case `cameras`(Fpp.Cameras)
        case `cameraRequest`(Fpp.CameraRequest)
        case `listen`(Fpp.ListenControl)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`displays`(let value): writer.message(1, value)
            case .`stream`(let value): writer.message(2, value)
            case .`microphone`(let value): writer.message(3, value)
            case .`clipboardFiles`(let value): writer.message(4, value)
            case .`capture`(let value): writer.message(5, value)
            case .`streamRequest`(let value): writer.message(10, value)
            case .`display`(let value): writer.message(11, value)
            case .`microphonePolicy`(let value): writer.message(16, value)
            case .`controlTurn`(let value): writer.message(17, value)
            case .`receiverStats`(let value): writer.message(7, value)
            case .`videoFeedback`(let value): writer.message(8, value)
            case .`forward`(let value): writer.message(24, value)
            case .`forwardStatus`(let value): writer.message(25, value)
            case .`cameras`(let value): writer.message(26, value)
            case .`cameraRequest`(let value): writer.message(27, value)
            case .`listen`(let value): writer.message(28, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing SessionBody variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 10, 11, 16, 17, 7, 8, 24, 25, 26, 27, 28]
            switch fields.lastOf(tags) {
            case 1: return .`displays`(try Fpp.Displays.decode(fields.message(1, oneof: tags)!))
            case 2: return .`stream`(try Fpp.StreamState.decode(fields.message(2, oneof: tags)!))
            case 3: return .`microphone`(try Fpp.MicrophoneState.decode(fields.message(3, oneof: tags)!))
            case 4: return .`clipboardFiles`(try Fpp.ClipboardPermission.decode(fields.message(4, oneof: tags)!))
            case 5: return .`capture`(try Fpp.CaptureControl.decode(fields.message(5, oneof: tags)!))
            case 10: return .`streamRequest`(try Fpp.StreamRequest.decode(fields.message(10, oneof: tags)!))
            case 11: return .`display`(try Fpp.DisplayRequest.decode(fields.message(11, oneof: tags)!))
            case 16: return .`microphonePolicy`(try Fpp.PolicyRequest.decode(fields.message(16, oneof: tags)!))
            case 17: return .`controlTurn`(try Fpp.TurnRequest.decode(fields.message(17, oneof: tags)!))
            case 7: return .`receiverStats`(try Fpp.ReceiverStats.decode(fields.message(7, oneof: tags)!))
            case 8: return .`videoFeedback`(try Fpp.VideoFeedback.decode(fields.message(8, oneof: tags)!))
            case 24: return .`forward`(try Fpp.Forward.decode(fields.message(24, oneof: tags)!))
            case 25: return .`forwardStatus`(try Fpp.ForwardStatus.decode(fields.message(25, oneof: tags)!))
            case 26: return .`cameras`(try Fpp.Cameras.decode(fields.message(26, oneof: tags)!))
            case 27: return .`cameraRequest`(try Fpp.CameraRequest.decode(fields.message(27, oneof: tags)!))
            case 28: return .`listen`(try Fpp.ListenControl.decode(fields.message(28, oneof: tags)!))
            default: return nil
            }
        }
    }

    enum DisplayOp: ProtoMessage {
        case `setMode`(Fpp.SetMode)
        case `setScale`(Fpp.SetScale)
        case `addVirtual`(Fpp.AddVirtual)
        case `remove`(Fpp.RemoveDisplay)
        case `enterExclusive`(Fpp.AddVirtual)
        case `exitExclusive`(Fpp.ExitExclusive)
        public func write(to writer: inout ProtoWriter) {
            switch self {
            case .`setMode`(let value): writer.message(1, value)
            case .`setScale`(let value): writer.message(2, value)
            case .`addVirtual`(let value): writer.message(3, value)
            case .`remove`(let value): writer.message(4, value)
            case .`enterExclusive`(let value): writer.message(5, value)
            case .`exitExclusive`(let value): writer.message(6, value)
            }
        }
        public static func decode(_ data: Foundation.Data) throws -> Self {
            guard let value = try read(ProtoFields(data)) else { throw WireError.malformed("Missing DisplayOp variant") }; return value
        }
        public static func read(_ fields: ProtoFields) throws -> Self? {
            let tags = [1, 2, 3, 4, 5, 6]
            switch fields.lastOf(tags) {
            case 1: return .`setMode`(try Fpp.SetMode.decode(fields.message(1, oneof: tags)!))
            case 2: return .`setScale`(try Fpp.SetScale.decode(fields.message(2, oneof: tags)!))
            case 3: return .`addVirtual`(try Fpp.AddVirtual.decode(fields.message(3, oneof: tags)!))
            case 4: return .`remove`(try Fpp.RemoveDisplay.decode(fields.message(4, oneof: tags)!))
            case 5: return .`enterExclusive`(try Fpp.AddVirtual.decode(fields.message(5, oneof: tags)!))
            case 6: return .`exitExclusive`(try Fpp.ExitExclusive.decode(fields.message(6, oneof: tags)!))
            default: return nil
            }
        }
    }

    enum Codec: Int32, CaseIterable, Sendable {
        case `unspecified` = 0
        case `h264` = 1
        case `hevc` = 2
        case `av1` = 3
    }

    enum Quality: Int32, CaseIterable, Sendable {
        case `auto` = 0
        case `low` = 1
        case `standard` = 2
        case `high` = 3
        case `ultra` = 4
        case `custom` = 5
    }

    enum WeakNetwork: Int32, CaseIterable, Sendable {
        case `bitrate` = 0
        case `frameRate` = 1
    }

    enum DisplayKind: Int32, CaseIterable, Sendable {
        case `physical` = 0
        case `virtual` = 1
        case `fallback` = 2
        case `foreign` = 3
        case `exclusive` = 4
        case `camera` = 5
    }

}
