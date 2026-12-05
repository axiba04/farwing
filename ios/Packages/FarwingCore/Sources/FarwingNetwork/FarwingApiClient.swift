import Foundation
import FarwingProtocol

public struct FarwingApiException: Error, Sendable, CustomStringConvertible {
    public var httpStatus: Int?
    public var error: ErrorBody
    public var requestId: String?
    public init(_ status: Int? = nil, _ error: ErrorBody, requestId: String? = nil) { httpStatus = status; self.error = error; self.requestId = requestId }
    public var description: String { "Farwing API error: \(error.code)" }
}
public struct HttpReply: Sendable {
    public let status: Int
    public let headers: [String: String]
    public let bytes: Data
    public init(status: Int, headers: [String: String] = [:], bytes: Data = Data()) {
        self.status = status; self.headers = headers; self.bytes = bytes
    }
    public func header(_ name: String) -> String? { headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value }
}
public protocol HttpTransport: Sendable { func perform(_ request: URLRequest) async throws -> HttpReply }

#if canImport(Security)
public final class URLSessionTransport: HttpTransport, @unchecked Sendable {
    private let session: URLSession
    public init(trust: TlsTrust = .systemCA) throws { session = try PinnedTlsTrust(trust).makeSession() }
    public func perform(_ request: URLRequest) async throws -> HttpReply {
        let (stream, response) = try await session.bytes(for: request)
        guard let response = response as? HTTPURLResponse else { throw WireError.malformed("Expected HTTP response") }
        guard response.expectedContentLength <= 8 * 1024 * 1024 else { throw WireError.limit("HTTP response size") }
        var bytes = Data()
        for try await byte in stream {
            guard bytes.count < 8 * 1024 * 1024 else { throw WireError.limit("HTTP response size") }
            bytes.append(byte)
        }
        let headers = response.allHeaderFields.reduce(into: [String: String]()) { result, entry in
            if let key = entry.key as? String, let value = entry.value as? String { result[key] = value }
        }
        return HttpReply(status: response.statusCode, headers: headers, bytes: bytes)
    }
    deinit { session.invalidateAndCancel() }
}
#endif

public actor FarwingApiClient {
    public enum Auth: Sendable { case none, device, session }
    public enum SavedKind: String, Sendable { case recent, favorites }
    public struct Wallpaper: Sendable { public let bytes: Data; public let mediaType: String?; public let etag: String?; public let notModified: Bool }
    private let origin: URL
    private let prefix: String
    private let key: FarwingCrypto.DeviceKey
    private let transport: any HttpTransport
    private let bearerToken: @Sendable () -> String?
    private let nowMs: @Sendable () -> Int64
    private var offset: Int64 = 0, lastTimestamp: Int64 = 0, generation = 0
    private var calibration: Task<API.ServerInfo, Error>?
    public init(origin: URL, key: FarwingCrypto.DeviceKey, transport: any HttpTransport,
        bearerToken: @escaping @Sendable () -> String? = { nil },
        nowMs: @escaping @Sendable () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) }) throws {
        guard let c = URLComponents(url: origin, resolvingAgainstBaseURL: false), c.scheme == "https", c.host?.isEmpty == false,
              c.user == nil, c.password == nil, c.query == nil, c.fragment == nil else { throw WireError.malformed("Expected Farwing HTTPS base URL") }
        self.origin = origin; self.key = key; self.transport = transport; self.bearerToken = bearerToken; self.nowMs = nowMs
        var prefix = c.percentEncodedPath; while prefix.hasSuffix("/") { prefix.removeLast() }; self.prefix = prefix
    }
    private func timestamp() -> Int64 { lastTimestamp = max(nowMs() + offset, lastTimestamp + 1); return lastTimestamp }
    public func serverInfo() async throws -> API.ServerInfo {
        if let calibration { return try await calibration.value }
        let task = Task { try await self.calibrate() }; calibration = task
        defer { calibration = nil }
        return try await task.value
    }
    private func calibrate() async throws -> API.ServerInfo {
        let start = nowMs()
        let info: API.ServerInfo = try await json("GET", ApiPath.SERVER, auth: .none)
        let end = nowMs()
        if info.timeMs > 0 {
            offset = info.timeMs - (start + (end - start) / 2)
            if lastTimestamp - (end + offset) >= Int64(Limits.REQUEST_SKEW_MS) { lastTimestamp = end + offset - 1 }
            generation += 1
        }
        return info
    }
    public func initDevice(_ profile: API.DeviceInitRequest) async throws -> API.DeviceInitResponse {
        let response = try await request("POST", path: ApiPath.DEVICE_INIT, auth: .none, retryClock: true, initProfile: profile)
        let value = try WireJson.decode(API.DeviceInitResponse.self, from: response.bytes)
        guard value.deviceId == key.deviceId else { throw FarwingApiException(nil, ErrorBody(code: ErrorCode.deviceMismatch.rawValue, message: "Server returned a different device identity")) }
        return value
    }
    public func wallpaper(_ id: String, etag: String? = nil) async throws -> Wallpaper {
        let result = try await request("GET", path: ApiPath.DEVICES, parts: [id, "wallpaper"], etag: etag, allowNotModified: true)
        return Wallpaper(bytes: result.bytes, mediaType: result.header("Content-Type"), etag: result.header("ETag"), notModified: result.status == 304)
    }
    public func uploadWallpaper(_ bytes: Data, contentType: String = "application/octet-stream") async throws -> API.WallpaperResponse {
        guard (1...Limits.MAX_WALLPAPER_BYTES).contains(bytes.count) else { throw WireError.limit("Wallpaper size") }
        let result = try await request("PUT", path: ApiPath.SELF_WALLPAPER, bytes: bytes, contentType: contentType)
        return try WireJson.decode(API.WallpaperResponse.self, from: result.bytes)
    }
    public func wake(_ id: String) async throws -> API.PowerReceipt { try await power(id: id, request: API.PowerRequest(action: .wake)) }
    public func json<T: Decodable>(_ method: String, _ path: String, bytes: Data? = nil, auth: Auth = .session,
        parts: [String] = [], query: [(String, String?)] = [], timeoutMs: Int = 15_000) async throws -> T {
        let reply = try await request(method, path: path, bytes: bytes, auth: auth, parts: parts, query: query, timeoutMs: timeoutMs)
        do { return try WireJson.decode(T.self, from: reply.bytes) }
        catch { throw FarwingApiException(reply.status, ErrorBody(code: "unknown", message: "Invalid Farwing JSON response"), requestId: reply.header(Headers.REQUEST_ID)) }
    }
    public func url(path: String, parts: [String] = [], query: [(String, String?)] = []) throws -> URL {
        var c = URLComponents(url: origin, resolvingAgainstBaseURL: false)!
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        var encoded = prefix + path
        for part in parts {
            guard !part.isEmpty, part != ".", part != "..", let escaped = part.addingPercentEncoding(withAllowedCharacters: allowed)
            else { throw WireError.malformed("Invalid path segment") }
            encoded += "/" + escaped
        }
        c.percentEncodedPath = encoded
        let pairs = query.compactMap { name, value -> String? in
            guard let value else { return nil }
            return (name.addingPercentEncoding(withAllowedCharacters: allowed) ?? "") + "=" + (value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")
        }
        c.percentEncodedQuery = pairs.isEmpty ? nil : pairs.joined(separator: "&")
        guard let result = c.url else { throw WireError.malformed("Invalid request URL") }; return result
    }
    private func request(_ method: String, path: String, bytes: Data? = nil, auth: Auth = .session,
        parts: [String] = [], query: [(String, String?)] = [], timeoutMs: Int = 15_000,
        contentType: String = "application/json", etag: String? = nil, allowNotModified: Bool = false,
        retryClock: Bool? = nil, initProfile: API.DeviceInitRequest? = nil) async throws -> HttpReply {
        let url = try url(path: path, parts: parts, query: query)
        let token = auth == .session ? bearerToken() : nil
        if auth == .session && (token?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false) {
            throw FarwingApiException(nil, ErrorBody(code: "unauthorized", message: "Session token required"))
        }
        let initialGeneration = generation
        for attempt in 0...1 {
            var bytes = bytes
            if var profile = initProfile {
                let at = timestamp(); profile.platform = .ios; profile.publicKey = key.publicKey; profile.timestamp = at
                profile.proof = try key.sign(FarwingCrypto.initProofMessage(publicKey: key.publicKey, timestampMs: at))
                bytes = try WireJson.encode(profile)
            }
            if contentType == "application/json", (bytes?.count ?? 0) > Limits.MAX_JSON_BODY { throw WireError.limit("JSON request size") }
            var request = URLRequest(url: url); request.httpMethod = method; request.timeoutInterval = Double(timeoutMs) / 1000
            if path != ApiPath.SERVER { request.setValue(String(PROTOCOL_VERSION), forHTTPHeaderField: Headers.PROTOCOL) }
            if let token { request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
            if let etag { request.setValue(etag, forHTTPHeaderField: "If-None-Match") }
            if auth != .none {
                let c = URLComponents(url: url, resolvingAgainstBaseURL: false)!
                let target = c.percentEncodedPath + (c.percentEncodedQuery.map { "?" + $0 } ?? ""), at = timestamp()
                request.setValue(key.deviceId, forHTTPHeaderField: Headers.DEVICE_ID)
                request.setValue(String(at), forHTTPHeaderField: Headers.TIMESTAMP)
                request.setValue(try key.sign(FarwingCrypto.requestMessage(method: method, pathAndQuery: target, timestampMs: at, body: bytes ?? Data())), forHTTPHeaderField: Headers.SIGNATURE)
            }
            request.httpBody = bytes ?? (["POST", "PUT", "PATCH"].contains(method) ? Data() : nil)
            if bytes != nil { request.setValue(contentType, forHTTPHeaderField: "Content-Type") }
            let reply = try await transport.perform(request)
            guard reply.bytes.count <= 8 * 1024 * 1024 else { throw WireError.limit("HTTP response size") }
            if (200...299).contains(reply.status) || (allowNotModified && reply.status == 304) { return reply }
            let error = (try? WireJson.decode(ErrorEnvelope.self, from: reply.bytes).error) ?? ErrorBody(code: "unknown", message: "HTTP \(reply.status)")
            if attempt == 0, retryClock ?? (auth != .none), reply.status == 401, error.code == "device_unauthorized" {
                if generation == initialGeneration { _ = try await serverInfo() }
                continue
            }
            throw FarwingApiException(reply.status, error, requestId: reply.header(Headers.REQUEST_ID))
        }
        throw WireError.malformed("Unreachable HTTP retry state")
    }
}
