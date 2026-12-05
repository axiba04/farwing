import Foundation

public struct FppFrame: Equatable, Sendable {
    public static let version = 2
    public static let headerSize = 10
    public static let maxFrame = 524_288
    public static let fragmentSize = 65_536 - headerSize
    public static let maxFileMessage = 32 * 1024 * 1024
    public static let maxClipboardMessage = 48 * 1024 * 1024
    public var type: Int32
    public var flags: Int
    public var requestId: UInt32
    public var body: Data
    public init(type: Int32, flags: Int = 0, requestId: UInt32 = 0, body: Data) {
        self.type = type; self.flags = flags; self.requestId = requestId; self.body = body
    }
    public init<M: ProtoMessage>(_ type: FrameType, _ message: M, flags: Int = 0, requestId: UInt32 = 0) {
        self.init(type: type.rawValue, flags: flags, requestId: requestId, body: message.encode())
    }
    public var frameType: FrameType? { FrameType(rawValue: type) }
    public var isResponse: Bool { flags & FppFlags.RESPONSE != 0 }
    public var isError: Bool { flags & FppFlags.ERROR != 0 }
    public static func messageLimit(_ type: Int32) -> Int {
        switch FrameType(rawValue: type) {
        case .file: return maxFileMessage
        case .clipboard: return maxClipboardMessage
        default: return maxFrame - headerSize
        }
    }
    public func encode() throws -> Data {
        guard (0...0xffff).contains(type), (0...255).contains(flags), body.count <= Self.maxFrame - Self.headerSize
        else { throw WireError.limit("Invalid FPP frame length or header") }
        var bytes: [UInt8] = [0x46, 0x57, 2, UInt8(flags), UInt8(type >> 8), UInt8(truncatingIfNeeded: type)]
        for shift in stride(from: 24, through: 0, by: -8) { bytes.append(UInt8(truncatingIfNeeded: requestId >> shift)) }
        return Data(bytes) + body
    }
    public func encodeFragments() throws -> [Data] {
        guard flags & FppFlags.MORE == 0, body.count <= Self.messageLimit(type) else { throw WireError.limit("FPP message limit") }
        if body.count <= Self.fragmentSize { return [try encode()] }
        guard requestId != 0 else { throw WireError.malformed("FPP pushes cannot be fragmented") }
        return try stride(from: 0, to: body.count, by: Self.fragmentSize).map { start in
            let end = min(start + Self.fragmentSize, body.count)
            return try FppFrame(type: type, flags: end < body.count ? flags | FppFlags.MORE : flags,
                requestId: requestId, body: body.subdata(in: start..<end)).encode()
        }
    }
    public static func decode(_ data: Data) throws -> FppFrame {
        guard (headerSize...maxFrame).contains(data.count) else { throw WireError.limit("FPP frame length") }
        let b = Array(data.prefix(headerSize))
        guard b[0] == 0x46, b[1] == 0x57, b[2] == version else { throw WireError.malformed("FPP magic or version") }
        let request = b[6..<10].reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        return FppFrame(type: Int32(b[4]) << 8 | Int32(b[5]), flags: Int(b[3]), requestId: request, body: Data(data.dropFirst(headerSize)))
    }
}

/// One instance per ordered data channel. All mutation is protected by the lock.
public final class FppReassembly: @unchecked Sendable {
    private struct Key: Hashable { let type: Int32; let id: UInt32; let response: Bool }
    private let lock = NSLock()
    private let maxBytes: Int?
    private let maxMessages: Int
    private let maxBufferedBytes: Int
    private var pending: [Key: Data] = [:]
    private var buffered = 0
    public init(maxBytes: Int? = nil, maxMessages: Int = 16, maxBufferedBytes: Int = 64 * 1024 * 1024) {
        precondition((maxBytes == nil || maxBytes! > 0) && (1...16).contains(maxMessages) && maxBufferedBytes > 0)
        self.maxBytes = maxBytes; self.maxMessages = maxMessages; self.maxBufferedBytes = maxBufferedBytes
    }
    public func push(_ frame: FppFrame) throws -> FppFrame? {
        lock.lock(); defer { lock.unlock() }
        let key = Key(type: frame.type, id: frame.requestId, response: frame.isResponse)
        let more = frame.flags & FppFlags.MORE != 0
        let size = pending[key]?.count ?? 0
        let limit = maxBytes ?? FppFrame.messageLimit(frame.type)
        guard frame.body.count <= limit - size else { discard(key); throw WireError.limit("FPP reassembly limit") }
        if pending[key] == nil && !more { return frame }
        guard frame.requestId != 0 else { throw WireError.malformed("Fragmented FPP push") }
        guard frame.body.count <= maxBufferedBytes - buffered else { discard(key); throw WireError.limit("FPP buffered bytes") }
        if pending[key] == nil {
            guard pending.count < maxMessages else { throw WireError.limit("FPP fragmented messages") }
            pending[key] = Data()
        }
        pending[key]!.append(frame.body); buffered += frame.body.count
        if more { return nil }
        var result = frame; result.body = pending[key]!
        discard(key); return result
    }
    private func discard(_ key: Key) { buffered -= pending.removeValue(forKey: key)?.count ?? 0 }
    public func clear() { lock.lock(); defer { lock.unlock() }; pending.removeAll(); buffered = 0 }
}

public extension Fpp.Hello {
    static func local(clientVersion: String, features: [String: UInt32]) -> Self {
        Self(protocolVersion: UInt32(PROTOCOL_VERSION), minProtocolVersion: UInt32(MIN_PROTOCOL_VERSION), clientVersion: clientVersion, features: features)
    }
    func level(_ feature: String) -> UInt32 { features[feature] ?? 0 }
    func has(_ feature: String) -> Bool { level(feature) > 0 }
    var compatible: Bool { protocolVersion >= MIN_PROTOCOL_VERSION && minProtocolVersion <= PROTOCOL_VERSION }
}
