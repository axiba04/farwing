import Foundation
import FarwingProtocol
#if canImport(Security)
import Security

public enum TlsTrust: Equatable, Sendable {
    case systemCA
    case customCA(pem: String)
    case certificatePin(host: String, sha256: String)
}

public final class PinnedTlsTrust: NSObject, URLSessionDelegate, URLSessionTaskDelegate, @unchecked Sendable {
    private let policy: TlsTrust
    private let anchors: [SecCertificate]
    private let pin: Data?
    public init(_ policy: TlsTrust = .systemCA) throws {
        self.policy = policy
        switch policy {
        case .systemCA: anchors = []; pin = nil
        case .certificatePin(let host, let sha256):
            guard !host.isEmpty else { throw WireError.malformed("Empty TLS pin host") }
            let value = sha256.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ":", with: "")
            let bytes = try FarwingCrypto.unhex(value)
            guard bytes.count == 32 else { throw WireError.malformed("Expected SHA-256 certificate fingerprint") }
            anchors = []; pin = bytes
        case .customCA(let pem):
            anchors = try Self.certificates(pem); pin = nil
        }
        super.init()
    }
    public func makeSession(configuration: URLSessionConfiguration = .ephemeral) -> URLSession {
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        return URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }
    public func evaluate(_ trust: SecTrust, host: String, now: Date = Date()) -> Bool {
        switch policy {
        case .systemCA:
            guard SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, host as CFString)) == errSecSuccess else { return false }
            return SecTrustEvaluateWithError(trust, nil)
        case .customCA:
            guard SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, host as CFString)) == errSecSuccess,
                  SecTrustSetAnchorCertificates(trust, anchors as CFArray) == errSecSuccess,
                  SecTrustSetAnchorCertificatesOnly(trust, true) == errSecSuccess else { return false }
            return SecTrustEvaluateWithError(trust, nil)
        case .certificatePin(let expectedHost, _):
            guard host.caseInsensitiveCompare(expectedHost) == .orderedSame,
                  let leaf = SecTrustGetCertificateAtIndex(trust, 0), let pin else { return false }
            let der = SecCertificateCopyData(leaf) as Data
            guard let validity = try? CertificateDER.validity(der), validity.0 <= now, now <= validity.1 else { return false }
            let actual = FarwingCrypto.sha256(der)
            return zip(actual, pin).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) } == 0
        }
    }
    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust,
              evaluate(trust, host: challenge.protectionSpace.host) else { completionHandler(.cancelAuthenticationChallenge, nil); return }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
    public func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }

    /// Reads an UNTRUSTED fingerprint, without saving or trusting it. The UI must confirm pin changes.
    public static func probeSha256(url: URL, timeout: TimeInterval = 10) async throws -> String {
        guard url.scheme?.lowercased() == "https", timeout > 0 else { throw WireError.malformed("Expected HTTPS probe URL") }
        let delegate = CertificateProbe()
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        var request = URLRequest(url: url); request.httpMethod = "HEAD"; request.timeoutInterval = timeout
        do { _ = try await session.data(for: request) }
        catch { if Task.isCancelled { throw CancellationError() }; if delegate.fingerprint == nil { throw error } }
        guard let result = delegate.fingerprint else { throw WireError.malformed("Missing server certificate") }
        return result
    }
    private static func certificates(_ pem: String) throws -> [SecCertificate] {
        let pattern = #"-----BEGIN CERTIFICATE-----([A-Za-z0-9+/=\s]+)-----END CERTIFICATE-----"#
        let expression = try NSRegularExpression(pattern: pattern)
        let text = pem as NSString
        let certificates = try expression.matches(in: pem, range: NSRange(location: 0, length: text.length)).map { match -> SecCertificate in
            let base64 = text.substring(with: match.range(at: 1)).filter { !$0.isWhitespace }
            guard let data = Data(base64Encoded: base64), try CertificateDER.isCA(data),
                  let certificate = SecCertificateCreateWithData(nil, data as CFData) else { throw WireError.malformed("Expected a CA certificate") }
            return certificate
        }
        guard !certificates.isEmpty else { throw WireError.malformed("PEM contains no CA certificates") }; return certificates
    }
}

private final class CertificateProbe: NSObject, URLSessionDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var value: String?
    var fingerprint: String? { lock.lock(); defer { lock.unlock() }; return value }
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust, let leaf = SecTrustGetCertificateAtIndex(trust, 0) {
            let fingerprint = FarwingCrypto.hex(FarwingCrypto.sha256(SecCertificateCopyData(leaf) as Data))
            lock.lock(); value = fingerprint; lock.unlock()
        }
        // Stop after the TLS certificate; never send an HTTP request over this untrusted connection.
        completionHandler(.cancelAuthenticationChallenge, nil)
    }
}

/// Minimal bounded DER reader for X.509 validity/basicConstraints (SecCertificateCopyValues is macOS-only).
enum CertificateDER {
    struct Node {
        let tag: UInt8, value: Data
        func children() throws -> [Node] { try parse(value) }
    }
    static func parse(_ data: Data) throws -> [Node] {
        let b = Array(data); var offset = 0, result: [Node] = []
        while offset < b.count {
            guard offset + 2 <= b.count else { throw WireError.malformed("Truncated DER") }
            let tag = b[offset], first = b[offset+1]; offset += 2
            var length = Int(first)
            if first & 128 != 0 {
                let count = Int(first & 127)
                guard (1...4).contains(count), count <= b.count - offset else { throw WireError.malformed("DER length") }
                length = 0
                for _ in 0..<count { length = (length << 8) | Int(b[offset]); offset += 1 }
            }
            guard length <= b.count - offset else { throw WireError.malformed("DER length") }
            result.append(Node(tag: tag, value: Data(b[offset..<offset+length]))); offset += length
        }
        return result
    }
    static func tbs(_ data: Data) throws -> [Node] {
        let roots = try parse(data)
        guard roots.count == 1, roots[0].tag == 0x30 else { throw WireError.malformed("X.509 certificate") }
        let certificate = try roots[0].children()
        guard certificate.count == 3, certificate[0].tag == 0x30 else { throw WireError.malformed("X.509 certificate") }
        return try certificate[0].children()
    }
    static func validity(_ data: Data) throws -> (Date, Date) {
        let fields = try tbs(data), index = fields.first?.tag == 0xa0 ? 4 : 3
        guard fields.indices.contains(index), fields[index].tag == 0x30 else { throw WireError.malformed("X.509 validity") }
        let times = try fields[index].children()
        guard times.count == 2 else { throw WireError.malformed("X.509 validity") }
        return try (date(times[0]), date(times[1]))
    }
    private static func date(_ node: Node) throws -> Date {
        guard let original = String(data: node.value, encoding: .ascii), original.hasSuffix("Z") else { throw WireError.malformed("X.509 time") }
        let value: String
        if node.tag == 0x17, original.count == 13, let year = Int(original.prefix(2)) { value = (year >= 50 ? "19" : "20") + original }
        else if node.tag == 0x18, original.count == 15 { value = original }
        else { throw WireError.malformed("X.509 time") }
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0); formatter.dateFormat = "yyyyMMddHHmmss'Z'"; formatter.isLenient = false
        guard let date = formatter.date(from: value), formatter.string(from: date) == value else { throw WireError.malformed("X.509 time") }
        return date
    }
    static func isCA(_ data: Data) throws -> Bool {
        let fields = try tbs(data)
        guard let ext = fields.first(where: { $0.tag == 0xa3 }), let sequence = try ext.children().first else { return false }
        for item in try sequence.children() {
            let fields = try item.children()
            if fields.first?.value == Data([0x55, 0x1d, 0x13]), let value = fields.last, value.tag == 4,
               let constraints = try parse(value.value).first {
                let values = try constraints.children()
                return values.first?.tag == 1 && values.first?.value == Data([0xff])
            }
        }
        return false
    }
}
#endif
