import Foundation
import CryptoKit

public enum FarwingCrypto {
    public struct DeviceKey: @unchecked Sendable {
        private let key: Curve25519.Signing.PrivateKey
        private init(_ key: Curve25519.Signing.PrivateKey) { self.key = key }
        public static func generate() -> Self { Self(Curve25519.Signing.PrivateKey()) }
        public static func fromSeed(_ seed: Data) throws -> Self {
            guard seed.count == 32 else { throw WireError.malformed("Ed25519 seed must have 32 bytes") }
            return try Self(Curve25519.Signing.PrivateKey(rawRepresentation: seed))
        }
        public var publicKey: String { base64Url(key.publicKey.rawRepresentation) }
        public var deviceId: String { try! deviceIdFromPublicKey(key.publicKey.rawRepresentation) }
        public func seed() -> Data { key.rawRepresentation }
        public func sign(_ message: Data) throws -> String { base64Url(try key.signature(for: message)) }
    }
    public static func verify(publicKey: String, message: Data, signature: String) -> Bool {
        do {
            let key = try decodeBase64Url(publicKey), signed = try decodeBase64Url(signature)
            guard key.count == 32, signed.count == 64,
                  EdwardsPoint.validPrimeOrder(key), EdwardsPoint.validPrimeOrder(Data(signed.prefix(32))) else { return false }
            return try Curve25519.Signing.PublicKey(rawRepresentation: key).isValidSignature(signed, for: message)
        } catch { return false }
    }
    public static func base64Url(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
    public static func decodeBase64Url(_ text: String) throws -> Data {
        let standard = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        guard let data = Data(base64Encoded: standard + String(repeating: "=", count: (4 - standard.utf8.count % 4) % 4)),
              base64Url(data) == text else { throw WireError.malformed("Noncanonical base64url") }
        return data
    }
    public static func sha256(_ bytes: Data) -> Data { Data(SHA256.hash(data: bytes)) }
    public static func hmac(_ key: Data, _ message: Data) -> Data { Data(HMAC<SHA256>.authenticationCode(for: message, using: SymmetricKey(data: key))) }
    public static func hex(_ bytes: Data) -> String { bytes.map { String(format: "%02x", $0) }.joined() }
    public static func unhex(_ text: String) throws -> Data {
        let chars = Array(text.utf8)
        guard chars.count % 2 == 0 else { throw WireError.malformed("Invalid hex") }
        var result = Data()
        for i in stride(from: 0, to: chars.count, by: 2) {
            guard let byte = UInt8(String(bytes: chars[i...i+1], encoding: .utf8) ?? "", radix: 16) else { throw WireError.malformed("Invalid hex") }
            result.append(byte)
        }
        return result
    }
    public static func deviceIdFromPublicKey(_ publicKey: String) throws -> String { try deviceIdFromPublicKey(decodeBase64Url(publicKey)) }
    public static func deviceIdFromPublicKey(_ publicKey: Data) throws -> String {
        guard publicKey.count == 32 else { throw WireError.malformed("Ed25519 public key must have 32 bytes") }
        let alphabet = Array("abcdefghijklmnopqrstuvwxyz234567".utf8)
        var bits: UInt32 = 0, available = 0, result = [UInt8]()
        for byte in sha256(publicKey).prefix(10) {
            bits = (bits << 8) | UInt32(byte); available += 8
            while available >= 5 { available -= 5; result.append(alphabet[Int((bits >> available) & 31)]) }
        }
        return String(decoding: result, as: UTF8.self)
    }
    public static func initProofMessage(publicKey: String, timestampMs: Int64) -> Data { Data("FWINIT2\n\(publicKey)\n\(timestampMs)".utf8) }
    public static func requestMessage(method: String, pathAndQuery: String, timestampMs: Int64, body: Data) -> Data {
        Data("FWREQ2\n\(asciiCase(method, upper: true))\n\(pathAndQuery)\n\(timestampMs)\n\(hex(sha256(body)))".utf8)
    }
    public static func dtlsIdentityMessage(sessionId: String, attemptId: String, role: String, fingerprints: [String]) -> Data {
        let sorted = Set(fingerprints.map { asciiCase($0.trimmingCharacters(in: .whitespacesAndNewlines), upper: false) })
            .sorted { $0.utf16.lexicographicallyPrecedes($1.utf16) }.joined(separator: ",")
        return Data("FWDTLS2\n\(sessionId)\n\(attemptId)\n\(role)\n\(sorted)".utf8)
    }
    public static func pakeBinding(key: Data, sessionId: String, role: String, fingerprints: [String]) -> String {
        base64Url(hmac(key, dtlsIdentityMessage(sessionId: sessionId, attemptId: "", role: role, fingerprints: fingerprints)))
    }
    public static func directProofMessage(role: String, ekm: Data) -> Data { Data("FWDIRECT2\n\(role)\n\(hex(ekm))".utf8) }
    public static func directConfirm(key: Data, role: String, ekm: Data) -> String { base64Url(hmac(key, Data("FWPAIR2\n\(role)\n\(hex(ekm))".utf8))) }
    public static func directConfirmMatches(key: Data, role: String, ekm: Data, received: String) -> Bool {
        macMatches(expected: directConfirm(key: key, role: role, ekm: ekm), received: received)
    }
    public static func macMatches(expected: String, received: String) -> Bool {
        guard let a = try? decodeBase64Url(expected), let b = try? decodeBase64Url(received), a.count == b.count else { return false }
        return zip(a, b).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
    }
    public static func lanAnnounceSigningBytes(_ announce: DirectJSON.LanAnnounce) throws -> Data {
        guard case .object(let fields) = try WireJson.value(announce, encodeDefaults: true) else { throw WireError.malformed("LAN announcement") }
        return try lanAnnounceSigningBytes(fields)
    }
    public static func lanAnnounceSigningBytes(_ fields: [String: JSONValue]) throws -> Data {
        var fields = fields; fields.removeValue(forKey: "sig")
        return try Data(("FWLAN2\n" + JSONValue.object(fields).canonical()).utf8)
    }
    private static func asciiCase(_ text: String, upper: Bool) -> String {
        String(decoding: text.utf8.map { byte in
            if upper && (97...122).contains(byte) { return byte - 32 }
            if !upper && (65...90).contains(byte) { return byte + 32 }
            return byte
        }, as: UTF8.self)
    }
}
