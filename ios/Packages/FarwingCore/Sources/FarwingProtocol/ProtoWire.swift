import Foundation

public enum WireError: Error, Equatable, Sendable {
    case malformed(String)
    case limit(String)
    case unsupported(String)
}

public enum Fpp {}

public protocol ProtoMessage: Equatable, Sendable {
    func write(to writer: inout ProtoWriter)
    static func decode(_ data: Data) throws -> Self
}

public extension ProtoMessage {
    func encode() -> Data {
        var writer = ProtoWriter()
        write(to: &writer)
        return writer.finish()
    }
}

public struct ProtoWriter: Sendable {
    private var data = Data()
    public init() {}
    public func finish() -> Data { data }
    private mutating func raw(_ bits: UInt64) {
        var value = bits
        while value >= 128 { data.append(UInt8(truncatingIfNeeded: value) | 0x80); value >>= 7 }
        data.append(UInt8(value))
    }
    private mutating func tag(_ number: Int, _ wire: UInt64) {
        precondition((1...0x1fffffff).contains(number))
        raw((UInt64(number) << 3) | wire)
    }
    private mutating func varint(_ number: Int, _ value: UInt64, _ present: Bool) {
        if value != 0 || present { tag(number, 0); raw(value) }
    }
    private mutating func fixed(_ number: Int, _ value: UInt64, _ size: Int, _ present: Bool) {
        if value != 0 || present {
            tag(number, size == 4 ? 5 : 1)
            for index in 0..<size { data.append(UInt8(truncatingIfNeeded: value >> (8 * index))) }
        }
    }
    public mutating func uint32(_ tag: Int, _ value: UInt32, present: Bool = false) { varint(tag, UInt64(value), present) }
    public mutating func uint64(_ tag: Int, _ value: UInt64, present: Bool = false) { varint(tag, value, present) }
    public mutating func int32(_ tag: Int, _ value: Int32, present: Bool = false) { varint(tag, UInt64(bitPattern: Int64(value)), present) }
    public mutating func int64(_ tag: Int, _ value: Int64, present: Bool = false) { varint(tag, UInt64(bitPattern: value), present) }
    public mutating func sint32(_ tag: Int, _ value: Int32, present: Bool = false) {
        uint32(tag, (UInt32(bitPattern: value) << 1) ^ UInt32(bitPattern: value >> 31), present: present)
    }
    public mutating func bool(_ tag: Int, _ value: Bool, present: Bool = false) { uint32(tag, value ? 1 : 0, present: present) }
    public mutating func fixed32(_ tag: Int, _ value: UInt32, present: Bool = false) { fixed(tag, UInt64(value), 4, present) }
    public mutating func fixed64(_ tag: Int, _ value: UInt64, present: Bool = false) { fixed(tag, value, 8, present) }
    public mutating func float(_ tag: Int, _ value: Float, present: Bool = false) {
        if value != 0 || present { fixed32(tag, value.bitPattern, present: true) }
    }
    public mutating func double(_ tag: Int, _ value: Double, present: Bool = false) {
        if value != 0 || present { fixed64(tag, value.bitPattern, present: true) }
    }
    public mutating func bytes(_ tag: Int, _ value: Data, present: Bool = false) {
        if !value.isEmpty || present { self.tag(tag, 2); raw(UInt64(value.count)); data.append(value) }
    }
    public mutating func string(_ tag: Int, _ value: String, present: Bool = false) { bytes(tag, Data(value.utf8), present: present) }
    public mutating func message<M: ProtoMessage>(_ tag: Int, _ value: M) { bytes(tag, value.encode(), present: true) }
    public mutating func packedUInt32(_ tag: Int, _ values: [UInt32]) { packed(tag, values.map(UInt64.init)) }
    public mutating func packedUInt64(_ tag: Int, _ values: [UInt64]) { packed(tag, values) }
    public mutating func packedInt32(_ tag: Int, _ values: [Int32]) { packed(tag, values.map { UInt64(bitPattern: Int64($0)) }) }
    private mutating func packed(_ tag: Int, _ values: [UInt64]) {
        guard !values.isEmpty else { return }
        var writer = ProtoWriter()
        for value in values { writer.raw(value) }
        bytes(tag, writer.finish(), present: true)
    }
}

private struct ProtoCursor {
    let data: [UInt8]
    var offset = 0
    let end: Int
    mutating func take(_ count: Int) throws -> Int {
        guard count >= 0, count <= end - offset else { throw WireError.malformed("Truncated protobuf field") }
        let start = offset; offset += count; return start
    }
    mutating func varint() throws -> UInt64 {
        var value: UInt64 = 0
        for index in 0..<10 {
            let position = try take(1)
            let next = data[position]
            guard index < 9 || next <= 1 else { throw WireError.malformed("Protobuf varint overflow") }
            value |= UInt64(next & 127) << (7 * index)
            if next < 128 { return value }
        }
        throw WireError.malformed("Invalid protobuf varint")
    }
    mutating func key() throws -> (Int, Int) {
        let bits = try varint()
        guard bits >> 3 > 0, bits >> 3 <= 0x1fffffff else { throw WireError.malformed("Invalid protobuf tag") }
        return (Int(bits >> 3), Int(bits & 7))
    }
    mutating func fixed(_ size: Int) throws -> UInt64 {
        let start = try take(size)
        return (0..<size).reduce(UInt64(0)) { $0 | (UInt64(data[start + $1]) << (8 * $1)) }
    }
    mutating func length() throws -> Int {
        let size = try varint()
        guard size <= UInt64(end - offset) else { throw WireError.malformed("Invalid protobuf field length") }
        return Int(size)
    }
    mutating func value(_ wire: Int) throws -> UInt64 {
        switch wire {
        case 0: return try varint()
        case 1: return try fixed(8)
        case 2: return UInt64(try length())
        case 5: return try fixed(4)
        default: throw WireError.malformed("Invalid protobuf wire type")
        }
    }
    mutating func skipGroup(_ tag: Int, _ depth: Int) throws {
        guard depth <= 64 else { throw WireError.limit("Protobuf group nesting") }
        while true {
            let (number, wire) = try key()
            if wire == 3 { try skipGroup(number, depth + 1) }
            else if wire == 4 {
                guard number == tag else { throw WireError.malformed("Mismatched protobuf group") }
                return
            } else if wire == 2 { let size = try length(); _ = try take(size) }
            else { _ = try value(wire) }
        }
    }
}

public struct ProtoFields: Sendable {
    private struct Field: Sendable { let tag: Int; let wire: Int; let bits: UInt64; let bytes: Data }
    private var fields: [Field] = []
    public init(_ data: Data) throws {
        var cursor = ProtoCursor(data: Array(data), end: data.count)
        while cursor.offset < cursor.end {
            let (tag, wire) = try cursor.key()
            if wire == 3 { try cursor.skipGroup(tag, 1); continue }
            let bits = try cursor.value(wire)
            let start = cursor.offset
            if wire == 2 { _ = try cursor.take(Int(bits)) }
            guard fields.count < 250_000 else { throw WireError.limit("Protobuf field count") }
            fields.append(Field(tag: tag, wire: wire, bits: bits, bytes: Data(cursor.data[start..<cursor.offset])))
        }
    }
    public func lastOf(_ tags: [Int]) -> Int? { fields.last { tags.contains($0.tag) }?.tag }
    private func checked(_ field: Field, _ wire: Int) throws -> Field {
        guard field.wire == wire else { throw WireError.malformed("Unexpected protobuf wire type") }
        return field
    }
    private func scalar(_ tag: Int, _ wire: Int) throws -> UInt64? {
        try fields.last { $0.tag == tag }.map { try checked($0, wire).bits }
    }
    public func uint32(_ tag: Int) throws -> UInt32? { try scalar(tag, 0).map { UInt32(truncatingIfNeeded: $0) } }
    public func uint64(_ tag: Int) throws -> UInt64? { try scalar(tag, 0) }
    public func int32(_ tag: Int) throws -> Int32? { try scalar(tag, 0).map { Int32(truncatingIfNeeded: $0) } }
    public func int64(_ tag: Int) throws -> Int64? { try scalar(tag, 0).map { Int64(bitPattern: $0) } }
    public func sint32(_ tag: Int) throws -> Int32? {
        try uint32(tag).map { Int32(bitPattern: $0 >> 1) ^ -Int32($0 & 1) }
    }
    public func bool(_ tag: Int) throws -> Bool? { try scalar(tag, 0).map { $0 != 0 } }
    public func fixed32(_ tag: Int) throws -> UInt32? { try scalar(tag, 5).map { UInt32(truncatingIfNeeded: $0) } }
    public func fixed64(_ tag: Int) throws -> UInt64? { try scalar(tag, 1) }
    public func float(_ tag: Int) throws -> Float? { try fixed32(tag).map { Float(bitPattern: $0) } }
    public func double(_ tag: Int) throws -> Double? { try fixed64(tag).map { Double(bitPattern: $0) } }
    public func bytes(_ tag: Int) throws -> Data? { try fields.last { $0.tag == tag }.map { try checked($0, 2).bytes } }
    private func utf8(_ data: Data) throws -> String {
        guard let value = String(data: data, encoding: .utf8) else { throw WireError.malformed("Invalid UTF-8") }
        return value
    }
    public func string(_ tag: Int) throws -> String? { try bytes(tag).map(utf8) }
    public func strings(_ tag: Int) throws -> [String] { try messages(tag).map(utf8) }
    public func messages(_ tag: Int) throws -> [Data] { try fields.filter { $0.tag == tag }.map { try checked($0, 2).bytes } }
    /// Merge singular message occurrences; another oneof variant resets the merge.
    public func message(_ tag: Int, oneof: [Int] = []) throws -> Data? {
        let start = fields.lastIndex { $0.tag != tag && oneof.contains($0.tag) }.map { $0 + 1 } ?? 0
        let matches = fields[start...].filter { $0.tag == tag }
        guard !matches.isEmpty else { return nil }
        var data = Data()
        for field in matches { data.append(try checked(field, 2).bytes) }
        return data
    }
    private func packed(_ tag: Int) throws -> [UInt64] {
        var values: [UInt64] = []
        for field in fields where field.tag == tag {
            if field.wire == 2 {
                var cursor = ProtoCursor(data: Array(field.bytes), end: field.bytes.count)
                while cursor.offset < cursor.end { values.append(try cursor.varint()) }
            } else { values.append(try checked(field, 0).bits) }
        }
        return values
    }
    public func packedUInt32(_ tag: Int) throws -> [UInt32] { try packed(tag).map { UInt32(truncatingIfNeeded: $0) } }
    public func packedUInt64(_ tag: Int) throws -> [UInt64] { try packed(tag) }
    public func packedInt32(_ tag: Int) throws -> [Int32] { try packed(tag).map { Int32(truncatingIfNeeded: $0) } }
}
