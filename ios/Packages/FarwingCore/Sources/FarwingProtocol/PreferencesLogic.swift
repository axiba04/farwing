import Foundation

public enum TrustMode: String, Codable, Sendable { case system = "SYSTEM", customCA = "CUSTOM_CA", pin = "PIN" }
public enum ToolbarVisibility: String, Codable, Sendable {
    case globalHide = "GLOBAL_HIDE", neverHide = "NEVER_HIDE"
    public init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        switch value {
        case "NEVER_HIDE", "ALWAYS": self = .neverHide
        case "GLOBAL_HIDE", "FADE", "EDGE": self = .globalHide
        default: throw WireError.malformed("Unknown toolbar visibility")
        }
    }
    public var title: String { self == .globalHide ? "全局隐藏" : "不隐藏" }
    public var detail: String { self == .globalHide ? "全局隐藏（5秒无操作自动收起）" : "不隐藏（常驻右侧快捷栏）" }
}
public enum InputMode: String, Codable, Sendable {
    case directTouch = "DIRECT_TOUCH", pointerMouse = "POINTER_MOUSE", trackpad = "TRACKPAD", immersiveMouse = "IMMERSIVE_MOUSE"
    public var isPointerMode: Bool { self == .pointerMouse || self == .trackpad }
}
public extension ServerConfiguration {
    func url() throws -> URL { try normalizeServerAddress(address) }
}
public func normalizeServerAddress(_ input: String) throws -> URL {
    let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard var c = URLComponents(string: value.contains("://") ? value : "https://" + value),
          c.scheme?.lowercased() == "https", c.host?.isEmpty == false, c.user == nil, c.password == nil,
          c.query == nil, c.fragment == nil else { throw WireError.malformed("请输入有效的 HTTPS 服务器地址") }
    while c.percentEncodedPath.hasSuffix("/") { c.percentEncodedPath.removeLast() }
    if c.percentEncodedPath.isEmpty { c.percentEncodedPath = "/" }
    guard let url = c.url else { throw WireError.malformed("Invalid HTTPS URL") }; return url
}
extension Credentials: CustomStringConvertible {
    public var description: String { "Credentials(account=\(account?.userId ?? "none"))" }
    public func token(nowSeconds: Int64 = Int64(Date().timeIntervalSince1970)) -> String? { access ?? (guestExpiresAt > nowSeconds ? guest : nil) }
}
public extension RemotePreferences {
    func mode() -> InputMode {
        ["POINTER_MOUSE", "TRACKPAD", "IMMERSIVE_MOUSE"].contains(inputMode) ? .pointerMouse : .directTouch
    }
    func capturesMouse() -> Bool { immersiveMouse || inputMode == "IMMERSIVE_MOUSE" }
    func substitutions() -> KeySubstitutions { KeySubstitutions(rightAltAsEscape: rightAltAsEscape, rightCtrlAsGui: rightCtrlAsGui, altCapsAsAltTab: altCapsAsAltTab) }
    /// Latest Android policy: the remote OS cursor is the single authoritative cursor.
    func stream(watchOnly: Bool = false) -> SessionJSON.StreamSettings {
        SessionJSON.StreamSettings(quality: quality, bitrateKbps: quality == .custom ? min(50_000, max(500, customBitrateKbps)) : 0,
            fps: fps, codec: codec, cursor: true)
    }
}
extension AppPreferences: CustomStringConvertible {
    public var description: String { "AppPreferences(configured=\(server != nil), lanOnly=\(lanOnly))" }
    public func deviceKey() throws -> FarwingCrypto.DeviceKey { try .fromSeed(FarwingCrypto.decodeBase64Url(seed)) }
    /// Swift dictionaries are not insertion ordered. The optional companion array persists LRU order;
    /// older Android/iOS documents without it still decode and receive a deterministic initial order.
    public mutating func updateDeviceDisplayPref(_ key: String, _ change: (inout DeviceDisplayPreference) -> Void) {
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        var value = deviceDisplayPrefs[key] ?? DeviceDisplayPreference(); change(&value)
        var seen = Set<String>()
        let order = (deviceDisplayOrder + deviceDisplayPrefs.keys.sorted()).filter {
            $0 != key && deviceDisplayPrefs[$0] != nil && seen.insert($0).inserted
        }
        deviceDisplayOrder = Array(order.suffix(63)) + [key]
        deviceDisplayPrefs[key] = value
        deviceDisplayPrefs = deviceDisplayPrefs.filter { deviceDisplayOrder.contains($0.key) }
    }
    public func effectiveDisplay(_ deviceKey: String?) -> EffectiveDisplayPreference {
        let saved = deviceKey.flatMap { deviceDisplayPrefs[$0] }
        return EffectiveDisplayPreference(fps: saved?.fps ?? remote.fps, quality: saved?.quality ?? remote.quality,
            customBitrateKbps: min(50_000, max(500, saved?.customBitrateKbps ?? remote.customBitrateKbps)),
            fillScreen: saved?.fillScreen ?? remote.fillScreen, screenId: saved?.screenId, width: saved?.width,
            height: saved?.height, scale: saved?.scale)
    }
    public func effectiveStream(_ deviceKey: String?, watchOnly: Bool = false) -> SessionJSON.StreamSettings {
        let saved = effectiveDisplay(deviceKey)
        var value = remote; value.fps = saved.fps; value.quality = saved.quality; value.customBitrateKbps = saved.customBitrateKbps
        return value.stream(watchOnly: watchOnly)
    }
}

public extension API.AssistJoin {
    var session: API.SessionTicket { API.SessionTicket(sessionId: sessionId, ticket: ticket, endpoints: endpoints,
        connectTimeoutMs: connectTimeoutMs, retryDelayMs: retryDelayMs, target: target) }
}
public extension RealtimeJSON.Envelope {
    func body<T: Decodable>(_ type: T.Type = T.self) throws -> T { try data.decode(type) }
    static func of<T: Encodable>(_ type: String, body: T) throws -> Self { Self(type: type, data: try WireJson.value(body)) }
}
public extension API {
    enum FriendRequestOutcome: Codable, Equatable, Sendable {
        case sent(FriendRequest), accepted(Friend)
        private enum CodingKeys: String, CodingKey { case sent, accepted, request, friend }
        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            if c.contains(.sent) { self = .sent(try c.nestedContainer(keyedBy: CodingKeys.self, forKey: .sent).decode(FriendRequest.self, forKey: .request)) }
            else if c.contains(.accepted) { self = .accepted(try c.nestedContainer(keyedBy: CodingKeys.self, forKey: .accepted).decode(Friend.self, forKey: .friend)) }
            else { throw WireError.malformed("Unknown friend request outcome") }
        }
        public func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .sent(let value): var nested = c.nestedContainer(keyedBy: CodingKeys.self, forKey: .sent); try nested.encode(value, forKey: .request)
            case .accepted(let value): var nested = c.nestedContainer(keyedBy: CodingKeys.self, forKey: .accepted); try nested.encode(value, forKey: .friend)
            }
        }
    }
}
