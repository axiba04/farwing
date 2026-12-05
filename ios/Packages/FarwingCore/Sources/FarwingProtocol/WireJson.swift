import Foundation

public extension CodingUserInfoKey {
    static let farwingEncodeDefaults = CodingUserInfoKey(rawValue: "farwing.encodeDefaults")!
}

public enum WireJson {
    public static func encode<T: Encodable>(_ value: T, encodeDefaults: Bool = false) throws -> Data {
        if let raw = value as? JSONValue { return Data(try raw.canonical().utf8) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        encoder.userInfo[.farwingEncodeDefaults] = encodeDefaults
        return try encoder.encode(value)
    }
    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        if type == JSONValue.self { return try JSONValue.parse(data) as! T }
        return try JSONDecoder().decode(type, from: data)
    }
    public static func value<T: Encodable>(_ value: T, encodeDefaults: Bool = false) throws -> JSONValue {
        try decode(JSONValue.self, from: encode(value, encodeDefaults: encodeDefaults))
    }
}

/// Preserves 64-bit integers; dictionaries are canonicalized recursively for FWLAN2.
public enum JSONValue: Equatable, Sendable, Codable {
    case null, bool(Bool), string(String), number(String), array([JSONValue]), object([String: JSONValue])
    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode(Int64.self) { self = .number(String(v)) }
        else if let v = try? c.decode(UInt64.self) { self = .number(String(v)) }
        else if let v = try? c.decode(Double.self), v.isFinite { self = .number(String(v)) }
        else if let v = try? c.decode([JSONValue].self) { self = .array(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .array(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        case .number(let v):
            if let n = Int64(v) { try c.encode(n) }
            else if let n = UInt64(v) { try c.encode(n) }
            else if let n = Double(v), n.isFinite { try c.encode(n) }
            else { throw WireError.malformed("Invalid JSON number") }
        }
    }
    public subscript(_ key: String) -> JSONValue? { if case .object(let value) = self { return value[key] }; return nil }
    /// Raw signed JSON retains number spelling (including 1.0 and exponent notation).
    public static func parse(_ data: Data) throws -> Self {
        var parser = SignedJSONParser(bytes: Array(data)); let value = try parser.value(depth: 0); parser.space()
        guard parser.offset == parser.bytes.count else { throw WireError.malformed("Trailing JSON data") }; return value
    }
    public var stringValue: String? { if case .string(let value) = self { return value }; return nil }
    public func decode<T: Decodable>(_ type: T.Type) throws -> T { try WireJson.decode(type, from: WireJson.encode(self)) }
    public func canonical() throws -> String {
        switch self {
        case .null: return "null"
        case .bool(let v): return v ? "true" : "false"
        case .number(let v):
            guard v.range(of: #"^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$"#, options: .regularExpression) != nil
            else { throw WireError.malformed("Invalid JSON number") }
            return v
        case .string(let v): return Self.quote(v)
        case .array(let v): return "[" + (try v.map { try $0.canonical() }.joined(separator: ",")) + "]"
        case .object(let v):
            let keys = v.keys.sorted { $0.utf16.lexicographicallyPrecedes($1.utf16) }
            return "{" + (try keys.map { Self.quote($0) + ":" + (try v[$0]!.canonical()) }.joined(separator: ",")) + "}"
        }
    }
    private static func quote(_ text: String) -> String {
        var result = "\""
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 34: result += "\\\""
            case 92: result += "\\\\"
            case 8: result += "\\b"
            case 9: result += "\\t"
            case 10: result += "\\n"
            case 12: result += "\\f"
            case 13: result += "\\r"
            case 0..<32: result += String(format: "\\u%04x", scalar.value)
            default: result.unicodeScalars.append(scalar)
            }
        }
        return result + "\""
    }
}

private struct SignedJSONParser {
    let bytes: [UInt8]; var offset = 0
    mutating func space() { while offset < bytes.count && [UInt8(32),9,10,13].contains(bytes[offset]) { offset += 1 } }
    mutating func consume(_ byte: UInt8) -> Bool { space(); guard offset < bytes.count,bytes[offset] == byte else { return false }; offset += 1; return true }
    mutating func string() throws -> String {
        space(); let start = offset; guard consume(34) else { throw WireError.malformed("JSON string") }
        var escaped = false
        while offset < bytes.count {
            let byte = bytes[offset]; offset += 1
            if escaped { escaped = false; continue }
            if byte == 92 { escaped = true; continue }
            if byte == 34 { return try JSONDecoder().decode(String.self,from: Data(bytes[start..<offset])) }
        }; throw WireError.malformed("Unterminated JSON string")
    }
    mutating func value(depth: Int) throws -> JSONValue {
        guard depth <= 64 else { throw WireError.limit("JSON nesting") }; space(); guard offset < bytes.count else { throw WireError.malformed("Missing JSON value") }
        switch bytes[offset] {
        case 34: return .string(try string())
        case 123:
            offset += 1; var values: [String:JSONValue] = [:]; if consume(125) { return .object(values) }
            while true {
                let key = try string(); guard consume(58) else { throw WireError.malformed("JSON colon") }; values[key] = try value(depth: depth+1)
                if consume(125) { break }; guard consume(44) else { throw WireError.malformed("JSON comma") }
            }; return .object(values)
        case 91:
            offset += 1; var values: [JSONValue] = []; if consume(93) { return .array(values) }
            while true { values.append(try value(depth: depth+1)); if consume(93) { break }; guard consume(44) else { throw WireError.malformed("JSON comma") } }; return .array(values)
        case 116: try literal("true"); return .bool(true)
        case 102: try literal("false"); return .bool(false)
        case 110: try literal("null"); return .null
        default:
            let start = offset
            while offset < bytes.count && [UInt8(45),43,46,48,49,50,51,52,53,54,55,56,57,69,101].contains(bytes[offset]) { offset += 1 }
            let text = String(decoding: bytes[start..<offset],as: UTF8.self), value = JSONValue.number(text)
            _ = try value.canonical(); return value
        }
    }
    private mutating func literal(_ text: String) throws {
        let literal = Array(text.utf8); guard literal.count <= bytes.count-offset,Array(bytes[offset..<offset+literal.count]) == literal else { throw WireError.malformed("JSON literal") }; offset += literal.count
    }
}

public enum Platform: String, Codable, CaseIterable, Sendable {
    case windows, macos, linux, android, ios, web, unknown
    public init(from decoder: Decoder) throws {
        self = Platform(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
    }
}

public struct ErrorBody: Codable, Equatable, Sendable {
    public var code: String
    public var message: String
    public var retryable: Bool
    public var details: JSONValue
    public init(code: String, message: String = "", retryable: Bool = false, details: JSONValue = .null) {
        self.code = code; self.message = message; self.retryable = retryable; self.details = details
    }
    private enum CodingKeys: String, CodingKey { case code, message, retryable, details }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        code = try c.decode(String.self, forKey: .code)
        message = try c.decodeIfPresent(String.self, forKey: .message) ?? ""
        retryable = try c.decodeIfPresent(Bool.self, forKey: .retryable) ?? false
        details = try c.decodeIfPresent(JSONValue.self, forKey: .details) ?? .null
    }
    public var reason: String? { details["reason"]?.stringValue }
    public var knownCode: ErrorCode { ErrorCode(rawValue: code) ?? .unknown }
}
public struct ErrorEnvelope: Codable, Equatable, Sendable {
    public var error: ErrorBody
    public init(error: ErrorBody) { self.error = error }
}
