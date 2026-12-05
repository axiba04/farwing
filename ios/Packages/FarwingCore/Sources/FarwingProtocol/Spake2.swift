import Foundation

/// Symmetric Ed25519 SPAKE2, byte-for-byte compatible with Android Spake2.kt.
/// A finished key must still pass FWAK2/FWPAIR2 peer confirmation before use.
public final class Spake2: @unchecked Sendable {
    public static let assistPakeSlots = 2
    public static let assistPakeIdentity = "farwing-assist-v2"
    private let lock = NSLock()
    private var scalar: Scalar25519?
    private let passwordHash: Data
    private let passwordScalar: Scalar25519
    private let blinded: Data
    private init(password: Data, scalar: Scalar25519) {
        self.scalar = scalar
        passwordHash = FarwingCrypto.sha256(password)
        passwordScalar = Self.passwordScalar(password)
        blinded = (EdwardsPoint.base.multiply(scalar.bytes) + EdwardsPoint.s.multiply(passwordScalar.bytes)).encode()
    }
    public static func start(_ code: String) -> Spake2 {
        var rng = SystemRandomNumberGenerator()
        var scalar: Scalar25519
        repeat { scalar = Scalar25519(reducingBigEndian: (0..<64).map { _ in UInt8.random(in: .min ... .max, using: &rng) }) }
        while scalar.isZero
        return Spake2(password: Data(code.utf8), scalar: scalar)
    }
    /// Deterministic interop seam; scalar is an unsigned big-endian integer in 1..<ORDER.
    public static func withScalar(code: String, scalarBigEndian: Data) throws -> Spake2 {
        guard scalarBigEndian.count <= 32 else { throw WireError.malformed("SPAKE2 scalar") }
        let scalar = Scalar25519(reducingBigEndian: Array(scalarBigEndian))
        let padded = Array(repeating: UInt8(0), count: 32 - scalarBigEndian.count) + Array(scalarBigEndian)
        guard !scalar.isZero, Array(scalar.bytes.reversed()) == padded else { throw WireError.malformed("SPAKE2 scalar outside order") }
        return Spake2(password: Data(code.utf8), scalar: scalar)
    }
    public func message() -> Data { Data([0x53]) + blinded }
    public func encodedMessage() -> String { FarwingCrypto.base64Url(message()) }
    public func finish(_ encodedPeer: String) throws -> Data { try finish(FarwingCrypto.decodeBase64Url(encodedPeer)) }
    public func finish(_ peer: Data) throws -> Data {
        lock.lock()
        let ephemeral = scalar; scalar = nil
        lock.unlock()
        guard let ephemeral else { throw WireError.malformed("SPAKE2 state already consumed") }
        guard peer.count == 33, peer.first == 0x53 else { throw WireError.malformed("Invalid symmetric SPAKE2 message") }
        let theirs = Data(peer.dropFirst())
        let element = try EdwardsPoint.decode(theirs) + EdwardsPoint.s.multiply(passwordScalar.negated.bytes)
        guard !element.isIdentity, element.multiply(Scalar25519.orderBytes).isIdentity else { throw WireError.malformed("Invalid SPAKE2 group element") }
        let shared = element.multiply(ephemeral.bytes).encode()
        let ordered = blinded.lexicographicallyPrecedes(theirs) ? blinded + theirs : theirs + blinded
        return FarwingCrypto.sha256(passwordHash + FarwingCrypto.sha256(Data(Self.assistPakeIdentity.utf8)) + ordered + shared)
    }
    public static func keyConfirm(key: Data, role: String, requestId: String) -> String {
        FarwingCrypto.base64Url(FarwingCrypto.hmac(key, Data("FWAK2\n\(role)\n\(requestId)".utf8)))
    }
    public static func keyConfirmMatches(key: Data, role: String, requestId: String, received: String) -> Bool {
        FarwingCrypto.macMatches(expected: keyConfirm(key: key, role: role, requestId: requestId), received: received)
    }
    private static func passwordScalar(_ password: Data) -> Scalar25519 {
        let prk = FarwingCrypto.hmac(Data(repeating: 0, count: 32), password)
        let info = Data("SPAKE2 pw".utf8)
        let first = FarwingCrypto.hmac(prk, info + Data([1]))
        let second = FarwingCrypto.hmac(prk, first + info + Data([2]))
        return Scalar25519(reducingBigEndian: Array(first + second.prefix(16)))
    }
}

private struct Scalar25519 {
    // ORDER = 7237005577332262213973186563042994240857116359379907606001950938285454250989.
    static let orderBytes = Array(try! FarwingCrypto.unhex("1000000000000000000000000000000014def9dea2f79cd65812631a5cf5d3ed").reversed())
    private static let order = (0..<16).map { UInt32(orderBytes[2 * $0]) | UInt32(orderBytes[2 * $0 + 1]) << 8 }
    private var limbs: [UInt32]
    init(reducingBigEndian input: [UInt8]) {
        limbs = Array(repeating: 0, count: 16)
        for byte in input {
            for bit in stride(from: 7, through: 0, by: -1) {
                var carry = UInt32((byte >> bit) & 1)
                for i in 0..<16 { let n = limbs[i] * 2 + carry; limbs[i] = n & 65535; carry = n >> 16 }
                if Self.greaterOrEqual(limbs, Self.order) { limbs = Self.subtract(limbs, Self.order) }
            }
        }
    }
    private init(limbs: [UInt32]) { self.limbs = limbs }
    var isZero: Bool { limbs.allSatisfy { $0 == 0 } }
    var bytes: [UInt8] { limbs.flatMap { [UInt8(truncatingIfNeeded: $0), UInt8(truncatingIfNeeded: $0 >> 8)] } }
    var negated: Self { isZero ? self : Self(limbs: Self.subtract(Self.order, limbs)) }
    private static func greaterOrEqual(_ a: [UInt32], _ b: [UInt32]) -> Bool {
        for i in stride(from: 15, through: 0, by: -1) where a[i] != b[i] { return a[i] > b[i] }
        return true
    }
    private static func subtract(_ a: [UInt32], _ b: [UInt32]) -> [UInt32] {
        var result = [UInt32](repeating: 0, count: 16), borrow: Int64 = 0
        for i in 0..<16 { let n = Int64(a[i]) - Int64(b[i]) - borrow; result[i] = UInt32(truncatingIfNeeded: n) & 65535; borrow = n < 0 ? 1 : 0 }
        return result
    }
}

/// 16 radix-2^16 limbs modulo 2^255-19. Products fit in Int64 (at most 16 * 65535^2).
private struct Field25519: Equatable {
    private var limbs: [Int64]
    private static let prime: [Int64] = [65517] + Array(repeating: 65535, count: 14) + [32767]
    static let zero = Self(0)
    static let one = Self(1)
    init(_ small: Int64) { var limbs = [Int64](repeating: 0, count: 16); limbs[0] = small; self.init(limbs: limbs) }
    private init(limbs: [Int64]) { self.limbs = Self.reduce(limbs) }
    init(canonical bytes: [UInt8]) throws {
        guard bytes.count == 32 else { throw WireError.malformed("Edwards field length") }
        let limbs = (0..<16).map { Int64(bytes[2 * $0]) | Int64(bytes[2 * $0 + 1]) << 8 }
        guard !Self.greaterOrEqual(limbs, Self.prime) else { throw WireError.malformed("Noncanonical Edwards point") }
        self.limbs = limbs
    }
    static func + (a: Self, b: Self) -> Self { Self(limbs: zip(a.limbs, b.limbs).map(+)) }
    static func - (a: Self, b: Self) -> Self { Self(limbs: (0..<16).map { a.limbs[$0] + 2 * prime[$0] - b.limbs[$0] }) }
    static func * (a: Self, b: Self) -> Self {
        var product = [Int64](repeating: 0, count: 32)
        for i in 0..<16 { for j in 0..<16 { product[i + j] += a.limbs[i] * b.limbs[j] } }
        for i in stride(from: 31, through: 16, by: -1) { product[i - 16] += product[i] * 38 }
        return Self(limbs: Array(product.prefix(16)))
    }
    private static func reduce(_ input: [Int64]) -> [Int64] {
        var v = input
        // Fixed carry schedule handles multiplication and the 2P subtraction bias.
        for _ in 0..<4 {
            for i in 0..<15 { let carry = v[i] >> 16; v[i] &= 65535; v[i + 1] += carry }
            let carry = v[15] >> 15; v[15] &= 32767; v[0] += 19 * carry
        }
        if greaterOrEqual(v, prime) {
            var borrow: Int64 = 0
            for i in 0..<16 { let n = v[i] - prime[i] - borrow; v[i] = n & 65535; borrow = n < 0 ? 1 : 0 }
        }
        return v
    }
    private static func greaterOrEqual(_ a: [Int64], _ b: [Int64]) -> Bool {
        for i in stride(from: 15, through: 0, by: -1) where a[i] != b[i] { return a[i] > b[i] }
        return true
    }
    var isOdd: Bool { limbs[0] & 1 != 0 }
    var isZero: Bool { self == .zero }
    var bytes: [UInt8] { limbs.flatMap { [UInt8(truncatingIfNeeded: $0), UInt8(truncatingIfNeeded: $0 >> 8)] } }
    func pow(_ exponentHex: String) -> Self {
        let exponent = Array(try! FarwingCrypto.unhex(exponentHex).reversed())
        var result = Self.one
        for bit in stride(from: 255, through: 0, by: -1) {
            result = result * result
            if exponent[bit / 8] & (1 << (bit % 8)) != 0 { result = result * self }
        }
        return result
    }
    var inverse: Self { pow("7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeb") }
    static func select(_ a: Self, _ b: Self, bit: UInt8) -> Self {
        let mask = -Int64(bit & 1)
        var result = a
        for i in 0..<16 { result.limbs[i] ^= (a.limbs[i] ^ b.limbs[i]) & mask }
        return result
    }
}

struct EdwardsPoint {
    private let x: Field25519, y: Field25519, z: Field25519, t: Field25519
    private static let d = (Field25519.zero - Field25519(121665)) * Field25519(121666).inverse
    private static let sqrtMinusOne = Field25519(2).pow("1ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffb")
    private static let identity = Self(x: .zero, y: .one, z: .one, t: .zero)
    static let base = try! decode(Data([0x58] + Array(repeating: 0x66, count: 31)))
    static let s = try! decode(FarwingCrypto.unhex("6f00dae87c1be1a73b5922ef431cd8f57879569c222d22b1cd71e8546ab8e6f1"))
    static func + (lhs: Self, rhs: Self) -> Self {
        let a = (lhs.y - lhs.x) * (rhs.y - rhs.x)
        let b = (lhs.y + lhs.x) * (rhs.y + rhs.x)
        let c = lhs.t * Self.d * rhs.t * Field25519(2)
        let d = lhs.z * rhs.z * Field25519(2)
        let e = b - a, f = d - c, g = d + c, h = b + a
        return Self(x: e * f, y: g * h, z: f * g, t: e * h)
    }
    func multiply(_ scalar: [UInt8]) -> Self {
        var sum = Self.identity
        for bit in stride(from: 252, through: 0, by: -1) {
            sum = sum + sum
            let added = sum + self, value = (scalar[bit / 8] >> (bit % 8)) & 1
            sum = Self(x: .select(sum.x, added.x, bit: value), y: .select(sum.y, added.y, bit: value),
                z: .select(sum.z, added.z, bit: value), t: .select(sum.t, added.t, bit: value))
        }
        return sum
    }
    var isIdentity: Bool { x.isZero && y == z }
    func encode() -> Data {
        let inverse = z.inverse, affineX = x * inverse
        var bytes = (y * inverse).bytes
        if affineX.isOdd { bytes[31] |= 128 }
        return Data(bytes)
    }
    static func decode(_ encoded: Data) throws -> Self {
        guard encoded.count == 32 else { throw WireError.malformed("Edwards point length") }
        var bytes = Array(encoded)
        let odd = bytes[31] & 128 != 0; bytes[31] &= 127
        let y = try Field25519(canonical: bytes), y2 = y * y
        let denominator = d * y2 + .one
        guard !denominator.isZero else { throw WireError.malformed("Invalid Edwards point") }
        let x2 = (y2 - .one) * denominator.inverse
        var x = x2.pow("0ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe")
        if x * x != x2 { x = x * sqrtMinusOne }
        guard x * x == x2, !(x.isZero && odd) else { throw WireError.malformed("Invalid Edwards point") }
        if x.isOdd != odd { x = .zero - x }
        return Self(x: x, y: y, z: .one, t: x * y)
    }
    static func validPrimeOrder(_ bytes: Data) -> Bool {
        guard let point = try? decode(bytes), !point.isIdentity else { return false }
        return point.multiply(Scalar25519.orderBytes).isIdentity
    }
}
