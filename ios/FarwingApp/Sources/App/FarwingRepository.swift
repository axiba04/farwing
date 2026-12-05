import Foundation
import Combine
import UIKit
import FarwingProtocol
import FarwingNetwork

struct ServerProbe { let configuration: ServerConfiguration; let info: API.ServerInfo; let fingerprint: String }
enum PresenceStatus { case offline, connecting, online, reconnecting }
struct AccountData {
    var devices: API.DeviceList?
    var friends: [API.Friend] = []
    var requests = API.FriendRequests()
    var records: [API.ConnectionRecord] = []
    var notices = API.NoticeList()
    var recent: [API.SavedDevice] = []
    var favorites: [API.SavedDevice] = []
    var authSessions: [API.AuthSession] = []
}
final class ServerConnection: @unchecked Sendable {
    let configuration: ServerConfiguration
    let api: FarwingApiClient
    let socketSession: URLSession
    let account: Bool
    init(_ configuration: ServerConfiguration, key: FarwingCrypto.DeviceKey, credentials: Credentials) throws {
        self.configuration = configuration; account = credentials.access != nil
        let trust = try Self.trust(configuration), token = credentials.token()
        api = try FarwingApiClient(origin: configuration.url(), key: key, transport: URLSessionTransport(trust: trust), bearerToken: { token })
        socketSession = try PinnedTlsTrust(trust).makeSession()
    }
    static func trust(_ configuration: ServerConfiguration) throws -> TlsTrust {
        switch configuration.mode {
        case .system: return .systemCA
        case .customCA: return .customCA(pem: configuration.trustMaterial)
        case .pin: return .certificatePin(host: try configuration.url().host ?? "", sha256: configuration.trustMaterial)
        }
    }
    func websocket() throws -> URL {
        let origin = try configuration.url()
        return origin.appendingPathComponent(String(WS_PATH.drop(while: { $0 == "/" })))
    }
    deinit { socketSession.invalidateAndCancel() }
}

@MainActor final class FarwingRepository: ObservableObject {
    @Published private(set) var preferences: AppPreferences
    @Published private(set) var data = AccountData()
    @Published private(set) var presenceStatus = PresenceStatus.offline
    @Published private(set) var lanDevices: [LanDiscoveryClient.Device] = []
    @Published private(set) var wallpapers: [String: Data] = [:]
    let store: PreferencesStore
    let key: FarwingCrypto.DeviceKey
    private(set) var connection: ServerConnection?
    private(set) var presence: RealtimeClient?
    private var presenceTask: Task<Void, Never>?, expiryTask: Task<Void, Never>?
    private var wallpaperEtags: [String: String] = [:]
    private let favoritesLock = AsyncMutex()
    var account: Bool { preferences.credentials.access != nil && !preferences.lanOnly }

    init(store: PreferencesStore) throws {
        self.store = store; preferences = store.state; key = try store.state.deviceKey()
        try rebuildConnection()
    }
    func updatePreferences(_ change: (inout AppPreferences) -> Void) throws {
        let before = preferences
        try store.update(change); preferences = store.state
        if before.server != preferences.server || before.credentials != preferences.credentials || before.lanOnly != preferences.lanOnly { try rebuildConnection() }
    }
    private func rebuildConnection() throws {
        presenceTask?.cancel(); expiryTask?.cancel()
        let old = presence; presence = nil; Task { await old?.close() }
        connection = nil; presenceStatus = .offline; data = AccountData(); wallpapers = [:]; wallpaperEtags = [:]
        guard !preferences.lanOnly, let server = preferences.server else { return }
        let active = try ServerConnection(server, key: key, credentials: preferences.credentials); connection = active
        guard preferences.credentials.token() != nil else { return }
        if active.account {
            presenceTask = Task { [weak self] in await self?.maintainPresence(active) }
            Task { [weak self] in try? await self?.refreshDevices(); try? await self?.refreshNotices() }
        } else {
            let expiry = preferences.credentials.guestExpiresAt
            expiryTask = Task { [weak self] in
                try? await sleepMilliseconds(max(0, expiry * 1_000 - Int64(Date().timeIntervalSince1970 * 1_000)))
                guard !Task.isCancelled, let self, self.connection === active else { return }
                try? self.updatePreferences { $0.credentials = Credentials() }
            }
        }
    }
    func requireConnection(account: Bool = false) throws -> ServerConnection {
        guard let connection, preferences.credentials.token() != nil, !account || connection.account else { throw AppFailure(account ? "此操作需要登录 Farwing 账号" : "请先登录或启用游客会话") }; return connection
    }
    func profile() -> API.DeviceInitRequest {
        API.DeviceInitRequest(installationId: preferences.installationId, name: preferences.alias.isEmpty ? UIDevice.current.model : preferences.alias,
            platform: .ios, os: "iOS \(UIDevice.current.systemVersion)", version: "0.1.0", policy: API.DevicePolicy(control: false, files: false, assist: false))
    }
    func probeServer(_ address: String, mode: TrustMode, pem: String) async throws -> ServerProbe {
        let url = try normalizeServerAddress(address)
        let fingerprint = try await PinnedTlsTrust.probeSha256(url: url)
        let material = mode == .pin ? fingerprint : (mode == .customCA ? pem.trimmingCharacters(in: .whitespacesAndNewlines) : "")
        guard mode != .customCA || (!material.isEmpty && material.utf8.count <= 100_000) else { throw AppFailure("请导入有效的 PEM CA 证书（不超过 100 KB）") }
        let config = ServerConfiguration(address: url.absoluteString, mode: mode, trustMaterial: material)
        let client = try ServerConnection(config, key: key, credentials: Credentials())
        let info = try await client.api.serverInfo()
        guard info.protocol.name == PROTOCOL_NAME, info.protocol.min <= UInt32(PROTOCOL_VERSION), info.protocol.max >= UInt32(PROTOCOL_VERSION) else { throw AppFailure("服务器协议版本不兼容") }
        return ServerProbe(configuration: config, info: info, fingerprint: fingerprint)
    }
    func saveServer(_ probe: ServerProbe) throws {
        try updatePreferences {
            if $0.server != probe.configuration { $0.credentials = Credentials(); $0.alias = ""; $0.wol = false; $0.recentRemarks = [:] }
            $0.server = probe.configuration; $0.lanOnly = false
        }
    }
    func localOnly() throws { try updatePreferences { $0.lanOnly = true; $0.credentials = Credentials(); $0.wol = false } }
    func login(_ username: String, _ password: String) async throws {
        guard let active = connection else { throw AppFailure("请先配置服务器") }
        _ = try await active.api.initDevice(profile())
        let result = try await active.api.login(request: API.LoginRequest(username: username.trimmingCharacters(in: .whitespacesAndNewlines), password: password))
        guard connection === active else { throw CancellationError() }
        try updatePreferences { $0.credentials = Credentials(access: result.accessToken, account: API.Me(userId: result.userId, username: result.username, nickname: result.nickname)); $0.lanOnly = false }
    }
    func guest() async throws {
        guard let active = connection else { throw AppFailure("请先配置服务器") }
        _ = try await active.api.initDevice(profile()); let guest = try await active.api.guestSession()
        guard connection === active else { throw CancellationError() }
        try updatePreferences { $0.credentials = Credentials(guest: guest.guestToken, guestExpiresAt: guest.expiresAt); $0.wol = false; $0.lanOnly = false }
    }
    func signOut() async throws {
        let old = connection
        try updatePreferences { $0.credentials = Credentials(); $0.wol = false; $0.recentRemarks = [:] }
        if let old { _ = try? await withTimeout(2_000) { try await old.api.logout() } }
    }
    func refreshDevices() async throws { let c = try requireConnection(account: true); let result = try await c.api.devices(); if connection === c { data.devices = result } }
    func detail(_ id: String) async throws -> API.DeviceDetail { try await requireConnection(account: true).api.deviceDetail(id: id) }
    func rename(_ id: String, _ name: String) async throws {
        let value = name.trimmingCharacters(in: .whitespacesAndNewlines); guard (1...64).contains(value.count) else { throw AppFailure("设备名称应为 1–64 个字符") }
        let c = try requireConnection(account: true); _ = try await c.api.renameDevice(id: id, request: API.RenameRequest(alias: value))
        guard connection === c else { return }; if id == key.deviceId { try updatePreferences { $0.alias = value } }; try await refreshDevices()
    }
    func deleteDevice(_ id: String) async throws { let c = try requireConnection(account: true); _ = try await c.api.deleteDevice(id: id); if connection === c { try await refreshDevices() } }
    func loadWallpaper(_ device: API.Device) async {
        guard !device.wallpaperUrl.isEmpty, let c = try? requireConnection(account: true) else { return }
        do {
            let reply = try await c.api.wallpaper(device.deviceId, etag: wallpaperEtags[device.deviceId])
            guard connection === c, !reply.notModified else { return }
            if wallpapers.values.reduce(0, { $0 + $1.count }) + reply.bytes.count > 16 * 1024 * 1024 { wallpapers = [:]; wallpaperEtags = [:] }
            wallpapers[device.deviceId] = reply.bytes; wallpaperEtags[device.deviceId] = reply.etag
        } catch let error as FarwingApiException where error.httpStatus == 403 || error.httpStatus == 404 {
            if connection === c { wallpapers[device.deviceId] = nil; wallpaperEtags[device.deviceId] = nil }
        } catch { /* Keep the last non-sensitive cached wallpaper while offline. */ }
    }
    func power(_ id: String, _ action: API.PowerAction) async throws {
        let receipt = try await requireConnection(account: true).api.power(id: id, request: API.PowerRequest(action: action))
        if action == .wake, let target = receipt.target { try await WolSender.wake(target) }
    }
    func scanLan() async throws {
        let devices = try await LanDiscoveryClient.discover().filter { $0.announce.deviceId != key.deviceId }; lanDevices = devices
        for device in devices { try rememberHost(device.announce.deviceId, key: device.announce.publicKey, name: device.announce.name, address: device.address, port: device.port) }
    }
    func rememberHost(_ id: String, key: String, name: String, address: String, port: Int) throws {
        let host = KnownLanHost(deviceId: id, publicKey: key, name: name.isEmpty ? id : name, address: address, port: port, seenAt: Int64(Date().timeIntervalSince1970 * 1_000))
        try updatePreferences { $0.knownHosts = mergeKnownHosts($0.knownHosts, [host]) }
    }
    func refreshSaved() async throws {
        let c = try requireConnection(account: true), recent = try await c.api.savedDevices(kind: .recent), favorites = try await c.api.savedDevices(kind: .favorites)
        if connection === c { data.recent = recent.saved; data.favorites = favorites.saved }
    }
    func saveRemark(_ item: API.SavedDevice, _ remark: String) async throws {
        let value = String(remark.prefix(64)); try updatePreferences { $0.recentRemarks[item.publisherDeviceId] = value }
        if item.isFavorite || data.favorites.contains(where: { $0.publisherDeviceId == item.publisherDeviceId }) { try await favorite(item, enabled: true, remark: value) }
    }
    func favorite(_ item: API.SavedDevice, enabled: Bool, remark: String? = nil) async throws {
        try await favoritesLock.withLock { try await self.saveFavoriteLocked(item, enabled: enabled, remark: remark) }
    }
    private func saveFavoriteLocked(_ item: API.SavedDevice, enabled: Bool, remark: String?) async throws {
        let c = try requireConnection(account: true), saved = try await c.api.savedDevices(kind: .favorites)
        var items = saved.saved.filter { $0.publisherDeviceId != item.publisherDeviceId }.map { API.FavoriteItem(connectId: $0.connectId, remark: $0.remark, favoritedAt: $0.favoritedAt ?? 0) }
        if enabled {
            guard assistDigits(item.connectId).count == 9 else { throw AppFailure("此设备没有有效的协助设备号") }
            items.append(API.FavoriteItem(connectId: item.connectId, remark: remark ?? preferences.recentRemarks[item.publisherDeviceId] ?? item.remark, favoritedAt: item.favoritedAt ?? Int64(Date().timeIntervalSince1970)))
        }
        _ = try await c.api.saveFavorites(request: API.FavoritesRequest(favorites: items)); if connection === c { try await refreshSaved() }
    }
    func refreshFriends() async throws { let c = try requireConnection(account: true), friends = try await c.api.friends(), requests = try await c.api.friendRequests(); if connection === c { data.friends = friends.friends; data.requests = requests } }
    func friendRequest(_ username: String) async throws { _ = try await requireConnection(account: true).api.sendFriendRequest(request: API.FriendRequestCreate(username: username)); try await refreshFriends() }
    func resolveFriendRequest(_ id: String, accept: Bool) async throws {
        let api = try requireConnection(account: true).api
        if accept { _ = try await api.acceptFriendRequest(id: id, request: API.FriendAccept(caps: Caps.DEFAULT_FRIEND)) }
        else { _ = try await api.rejectFriendRequest(id: id) }; try await refreshFriends()
    }
    func cancelFriendRequest(_ id: String) async throws { _ = try await requireConnection(account: true).api.cancelFriendRequest(id: id); try await refreshFriends() }
    func removeFriend(_ id: String) async throws { _ = try await requireConnection(account: true).api.removeFriend(userId: id); try await refreshFriends() }
    func grants(_ id: String) async throws -> API.Grants { try await requireConnection(account: true).api.grants(userId: id) }
    func saveGrants(_ id: String, _ grants: API.Grants) async throws { _ = try await requireConnection(account: true).api.putGrants(userId: id, value: grants) }
    func refreshRecords() async throws { let c = try requireConnection(account: true), records = try await c.api.records(limit: 100); if connection === c { data.records = records } }
    func refreshNotices() async throws { let c = try requireConnection(account: true), notices = try await c.api.notices(limit: 100); if connection === c { data.notices = notices } }
    func markRead(_ id: Int64? = nil) async throws { _ = try await requireConnection(account: true).api.markNoticesRead(value: API.NoticeRead(ids: id.map { [$0] } ?? [], all: id == nil)); try await refreshNotices() }
    func refreshLogins() async throws { let c = try requireConnection(account: true), sessions = try await c.api.authSessions(); if connection === c { data.authSessions = sessions.sessions } }
    func revokeLogin(_ id: String) async throws { _ = try await requireConnection(account: true).api.revokeAuthSession(deviceId: id); try await refreshLogins() }
    func changeWol(_ enabled: Bool) throws { if enabled { _ = try requireConnection(account: true) }; try updatePreferences { $0.wol = enabled } }

    private func maintainPresence(_ active: ServerConnection) async {
        var registered = false, delay: Int64 = 1_000
        while !Task.isCancelled, connection === active {
            do {
                if !registered { _ = try await active.api.initDevice(profile()); registered = true }
                let rt = try RealtimeClient(endpoint: active.websocket(), ticketProvider: { try await active.api.presenceTicket().ticket }, socketFactory: { URLSessionRealtimeSocket(session: active.socketSession, request: $0) })
                presence = rt
                let events = Task { [weak self] in for await envelope in rt.events.stream() { await self?.handlePush(active, envelope) } }
                var terminalCode: Int?
                do {
                    try await rt.start()
                    for await state in rt.state.stream() {
                        guard !Task.isCancelled, connection === active else { break }
                        switch state {
                        case .idle, .connecting: presenceStatus = .connecting
                        case .ready: presenceStatus = .online; delay = 1_000
                        case .reconnecting: presenceStatus = .reconnecting
                        case .closed(let close): presenceStatus = .offline; terminalCode = close.code
                        }
                        if case .closed = state { break }
                    }
                } catch { presenceStatus = .offline }
                events.cancel(); await rt.close(); if presence === rt { presence = nil }
                if terminalCode != RealtimeClose.INVALID_TICKET { return }
            } catch let error as FarwingApiException where [ErrorCode.sessionRevoked.rawValue, ErrorCode.deviceMismatch.rawValue].contains(error.error.code) {
                if connection === active { try? updatePreferences { $0.credentials = Credentials(); $0.wol = false } }; return
            } catch { if Task.isCancelled { return } }
            presenceStatus = .reconnecting; try? await sleepMilliseconds(delay); delay = min(30_000, delay * 2)
        }
    }
    private func handlePush(_ active: ServerConnection, _ envelope: RealtimeJSON.Envelope) async {
        guard connection === active else { return }
        switch envelope.type {
        case RealtimeType.DEVICE_CHANGED: try? await refreshDevices()
        case RealtimeType.FRIEND_CHANGED: try? await refreshFriends()
        case RealtimeType.NOTICE: try? await refreshNotices()
        case RealtimeType.WOL_WAKE:
            guard preferences.wol, let wake = try? envelope.body(RealtimeJSON.WolWake.self) else { return }
            do { try await WolSender.wake(wake.target); _ = try await active.api.reportPowerResult(id: wake.requestId, request: API.PowerResult(code: 0)) }
            catch { _ = try? await active.api.reportPowerResult(id: wake.requestId, request: API.PowerResult(code: 1, message: "Wake-on-LAN send failed")) }
        default: break
        }
    }
}
