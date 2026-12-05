// REST method/path/body/query mappings extracted from Android FarwingApiClient.kt.
import Foundation
import FarwingProtocol

public extension FarwingApiClient {
    func login(request: API.LoginRequest) async throws -> API.LoginResponse {
        try await json("POST", ApiPath.LOGIN, bytes: try WireJson.encode(request), auth: .device)
    }
    func logout() async throws -> API.Empty {
        try await json("POST", ApiPath.LOGOUT)
    }
    func me() async throws -> API.Me {
        try await json("GET", ApiPath.ME)
    }
    func authSessions() async throws -> API.AuthSessions {
        try await json("GET", ApiPath.AUTH_SESSIONS)
    }
    func revokeAuthSession(deviceId: String) async throws -> API.Empty {
        try await json("DELETE", ApiPath.AUTH_SESSIONS, parts: [deviceId])
    }
    func guestSession() async throws -> API.GuestSession {
        try await json("POST", ApiPath.GUEST_SESSION, auth: .device)
    }
    func devices() async throws -> API.DeviceList {
        try await json("GET", ApiPath.DEVICES)
    }
    func deviceDetail(id: String) async throws -> API.DeviceDetail {
        try await json("GET", ApiPath.DEVICES, parts: [id, "detail"])
    }
    func renameDevice(id: String, request: API.RenameRequest) async throws -> API.RenameResponse {
        try await json("PATCH", ApiPath.DEVICES, bytes: try WireJson.encode(request), parts: [id])
    }
    func deleteDevice(id: String) async throws -> API.Empty {
        try await json("DELETE", ApiPath.DEVICES, parts: [id])
    }
    func power(id: String, request: API.PowerRequest) async throws -> API.PowerReceipt {
        try await json("POST", ApiPath.DEVICES, bytes: try WireJson.encode(request), parts: [id, "power"])
    }
    func setWolInfo(request: API.WolInfoRequest) async throws -> API.WolInfoResponse {
        try await json("PUT", ApiPath.SELF_WOL, bytes: try WireJson.encode(request))
    }
    func reportPowerResult(id: String, request: API.PowerResult) async throws -> API.Empty {
        try await json("POST", ApiPath.POWER_RESULTS, bytes: try WireJson.encode(request), parts: [id, "result"])
    }
    func setPolicy(policy: API.DevicePolicy) async throws -> API.DevicePolicy {
        try await json("PUT", ApiPath.SELF_POLICY, bytes: try WireJson.encode(policy))
    }
    func friendAccess() async throws -> API.FriendAccessList {
        try await json("GET", ApiPath.SELF_FRIEND_ACCESS)
    }
    func presenceTicket() async throws -> API.PresenceTicket {
        try await json("POST", ApiPath.PRESENCE_TICKET)
    }
    func createSession(request: API.CreateSessionRequest) async throws -> API.SessionTicket {
        try await json("POST", ApiPath.SESSIONS, bytes: try WireJson.encode(request))
    }
    func refreshSessionTicket(sessionId: String) async throws -> API.SessionTicket {
        try await json("POST", ApiPath.SESSIONS, parts: [sessionId, "ticket"])
    }
    func assistIdentity() async throws -> API.AssistIdentity {
        try await json("POST", ApiPath.ASSIST_IDENTITY)
    }
    func assistJoin(request: API.AssistJoinRequest) async throws -> API.AssistPending {
        try await json("POST", ApiPath.ASSIST_JOIN, bytes: try WireJson.encode(request), timeoutMs: Limits.ASSIST_HOST_REPLY_WAIT_MS + 10_000)
    }
    func assistAccept(id: String, request: API.AssistAcceptRequest) async throws -> API.AssistJoin {
        try await json("POST", ApiPath.ASSIST_REQUESTS, bytes: try WireJson.encode(request), parts: [id, "accept"], timeoutMs: Limits.ASSIST_DECISION_WAIT_MS + 10_000)
    }
    func assistCancel(id: String) async throws -> API.Empty {
        try await json("POST", ApiPath.ASSIST_REQUESTS, parts: [id, "cancel"])
    }
    func assistPakeReply(id: String, request: API.AssistPakeReply) async throws -> API.Empty {
        try await json("POST", ApiPath.ASSIST_REQUESTS, bytes: try WireJson.encode(request), parts: [id, "pake"])
    }
    func assistDecision(id: String, request: API.AssistDecision) async throws -> API.Empty {
        try await json("POST", ApiPath.ASSIST_REQUESTS, bytes: try WireJson.encode(request), parts: [id, "decision"])
    }
    func savedDevices(kind: SavedKind) async throws -> API.SavedList {
        try await json("GET", ApiPath.ASSIST_SAVED, parts: [kind.rawValue])
    }
    func saveFavorites(request: API.FavoritesRequest) async throws -> API.SavedList {
        try await json("PUT", ApiPath.ASSIST_SAVED, bytes: try WireJson.encode(request), parts: [SavedKind.favorites.rawValue])
    }
    func deleteSaved(kind: SavedKind, deviceId: String) async throws -> API.Empty {
        try await json("DELETE", ApiPath.ASSIST_SAVED, parts: [kind.rawValue, deviceId])
    }
    func clearSaved(kind: SavedKind) async throws -> API.Empty {
        try await json("DELETE", ApiPath.ASSIST_SAVED, parts: [kind.rawValue])
    }
    func friends() async throws -> API.FriendList {
        try await json("GET", ApiPath.FRIENDS)
    }
    func removeFriend(userId: String) async throws -> API.Empty {
        try await json("DELETE", ApiPath.FRIENDS, parts: [userId])
    }
    func friendRequests() async throws -> API.FriendRequests {
        try await json("GET", ApiPath.FRIEND_REQUESTS)
    }
    func sendFriendRequest(request: API.FriendRequestCreate) async throws -> API.FriendRequestOutcome {
        try await json("POST", ApiPath.FRIEND_REQUESTS, bytes: try WireJson.encode(request))
    }
    func acceptFriendRequest(id: String, request: API.FriendAccept) async throws -> API.Friend {
        try await json("POST", ApiPath.FRIEND_REQUESTS, bytes: try WireJson.encode(request), parts: [id, "accept"])
    }
    func rejectFriendRequest(id: String) async throws -> API.Empty {
        try await json("POST", ApiPath.FRIEND_REQUESTS, parts: [id, "reject"])
    }
    func cancelFriendRequest(id: String) async throws -> API.Empty {
        try await json("DELETE", ApiPath.FRIEND_REQUESTS, parts: [id])
    }
    func grants(userId: String) async throws -> API.Grants {
        try await json("GET", ApiPath.GRANTS, parts: [userId])
    }
    func putGrants(userId: String, value: API.Grants) async throws -> API.Grants {
        try await json("PUT", ApiPath.GRANTS, bytes: try WireJson.encode(value), parts: [userId])
    }
    func records(deviceId: String? = nil, before: Int64? = nil, limit: UInt32? = nil) async throws -> [API.ConnectionRecord] {
        try await json("GET", ApiPath.RECORDS, query: [("device", deviceId), ("before", before.map { String($0) }), ("limit", limit.map { String($0) })])
    }
    func reportRecord(record: API.RecordReport) async throws -> API.Empty {
        try await json("POST", ApiPath.RECORD_REPORTS, bytes: try WireJson.encode(record))
    }
    func accountEvents(before: Int64? = nil, limit: UInt32? = nil) async throws -> [API.AccountEvent] {
        try await json("GET", ApiPath.ACCOUNT_EVENTS, query: [("before", before.map { String($0) }), ("limit", limit.map { String($0) })])
    }
    func deviceEvent(event: API.DeviceEvent) async throws -> API.Empty {
        try await json("POST", ApiPath.SELF_EVENTS, bytes: try WireJson.encode(event))
    }
    func notices(before: Int64? = nil, after: Int64? = nil, limit: UInt32? = nil) async throws -> API.NoticeList {
        try await json("GET", ApiPath.NOTICES, query: [("before", before.map { String($0) }), ("after", after.map { String($0) }), ("limit", limit.map { String($0) })])
    }
    func markNoticesRead(value: API.NoticeRead) async throws -> API.Empty {
        try await json("POST", ApiPath.NOTICES_READ, bytes: try WireJson.encode(value))
    }
    func noticeSettings() async throws -> API.NoticeSettings {
        try await json("GET", ApiPath.NOTICE_SETTINGS)
    }
    func putNoticeSettings(value: API.NoticeSettings) async throws -> API.NoticeSettings {
        try await json("PUT", ApiPath.NOTICE_SETTINGS, bytes: try WireJson.encode(value))
    }
    func subscribe(room: String, value: API.SubscribeRequest) async throws -> API.Subscription {
        try await json("POST", ApiPath.SFU_ROOMS, bytes: try WireJson.encode(value), parts: [room, "subscribe"])
    }
    func setSubscriptionLayer(room: String, sessionId: String, value: API.LayerRequest) async throws -> API.Empty {
        try await json("PUT", ApiPath.SFU_ROOMS, bytes: try WireJson.encode(value), parts: [room, "subscribe", sessionId, "layer"])
    }
    func unsubscribe(room: String, sessionId: String, connection: UInt32) async throws -> API.Empty {
        try await json("DELETE", ApiPath.SFU_ROOMS, parts: [room, "subscribe", sessionId, String(connection)])
    }
}
