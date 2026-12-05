// Literal constants from Android Protocol.kt, FppConstants.kt and JSON DTO files.
import Foundation

public let PROTOCOL_NAME = "farwing"
public let PROTOCOL_VERSION = 3
public let MIN_PROTOCOL_VERSION = 3
public let API_PREFIX = "/api/v2"
public let WS_PATH = "/api/v2/ws"
public enum Headers {
    public static let PROTOCOL = "x-farwing-protocol"
    public static let REQUEST_ID = "x-farwing-request-id"
    public static let DEVICE_ID = "x-farwing-device-id"
    public static let TIMESTAMP = "x-farwing-timestamp"
    public static let SIGNATURE = "x-farwing-signature"
    public static let TICKET = "x-farwing-ticket"
    public static let RESUME = "x-farwing-resume"
}
public enum Limits {
    public static let MAX_JSON_BODY = 64 * 1024
    public static let MAX_WALLPAPER_BYTES = 4 * 1024 * 1024
    public static let MAX_WS_FRAME = 1024 * 1024
    public static let MAX_SDP_BYTES = 1024 * 1024
    public static let MAX_CANDIDATE_BYTES = 2 * 1024
    public static let MAX_CANDIDATES = 256
    public static let WS_RATE_PER_SECOND = 200
    public static let WS_RATE_BURST = 400
    public static let MAX_PEER_FRAME = 524_288
    public static let ASSIST_DECISION_WAIT_MS = 65_000
    public static let ASSIST_HOST_REPLY_WAIT_MS = 10_000
    public static let TICKET_TTL_SECONDS = 60
    public static let RESUME_TTL_SECONDS = 300
    public static let REQUEST_SKEW_MS = 300_000
    public static let SIGNATURE_REPLAY_WINDOW_S = 600
    public static let DEFAULT_MAX_PARTICIPANTS = 8
    public static let MAX_PARTICIPANTS = 16
    public static let ACCESS_TOKEN_IDLE_DAYS = 30
}
public enum Timing {
    public static let CONNECT_TIMEOUT_MS = 10_000
    public static let RETRY_DELAY_MS = 1_000
    public static let MAX_RECONNECT_DELAY_S = 30
    public static let HEARTBEAT_MS = 20_000
    public static let IDLE_TIMEOUT_MS = 60_000
    public static let REQUEST_TIMEOUT_MS = 10_000
    public static let RESUME_CHECK_INTERVAL_S = 30
    public static let RESUME_MAX_AGE_S = 300
}
public enum Capability {
    public static let HOST = "host"
    public static let FILES = "files"
    public static let PORTS = "ports"
    public static let POWER = "power"
    public static let WAKE_ON_LAN = "wake_on_lan"
    public static let ASSIST = "assist"
}
public enum Caps {
    public static let VIEW = "view"
    public static let CONTROL = "control"
    public static let CLIPBOARD = "clipboard"
    public static let FILES = "files"
    public static let PORTS = "ports"
    public static let POWER = "power"
    public static let AUDIO = "audio"
    public static let MICROPHONE = "microphone"
    public static let DISPLAY = "display"
    public static let DIAGNOSTICS = "diagnostics"
    public static let ANNOTATION = "annotation"
    public static let CAMERA = "camera"
    public static let LISTEN = "listen"
    public static let ALL = [VIEW, CONTROL, CLIPBOARD, FILES, PORTS, POWER, AUDIO, MICROPHONE, DISPLAY, DIAGNOSTICS, ANNOTATION, CAMERA, LISTEN]
    public static let DEFAULT_FRIEND = [VIEW, AUDIO, ANNOTATION]
    public static let DEFAULT_ASSIST = [VIEW, CONTROL, CLIPBOARD, AUDIO, ANNOTATION]
    public static let WEB = [VIEW, CONTROL, CLIPBOARD, FILES, AUDIO, MICROPHONE, ANNOTATION, CAMERA, LISTEN]
}
public enum ErrorReason {
    public static let LOGIN_FAILED = "login_failed"
    public static let PASSWORD_INCORRECT = "password_incorrect"
    public static let CURRENT_PASSWORD_INCORRECT = "current_password_incorrect"
    public static let TOTP_REQUIRED = "totp_required"
    public static let TOTP_CODE_INCORRECT = "totp_code_incorrect"
    public static let TOTP_ADMIN_ONLY = "totp_admin_only"
    public static let TOTP_ALREADY_ENABLED = "totp_already_enabled"
    public static let TOTP_SETUP_REQUIRED = "totp_setup_required"
    public static let ADMIN_REQUIRED = "admin_required"
    public static let ADMIN_NETWORK_DENIED = "admin_network_denied"
    public static let GUESTS_DISABLED = "guests_disabled"
    public static let CLOCK_SKEW = "clock_skew"
    public static let USERNAME_INVALID = "username_invalid"
    public static let USERNAME_TAKEN = "username_taken"
    public static let PASSWORD_TOO_SHORT = "password_too_short"
    public static let PASSWORD_TOO_LONG = "password_too_long"
    public static let NICKNAME_INVALID = "nickname_invalid"
    public static let DEVICE_NAME_INVALID = "device_name_invalid"
    public static let INVITE_INVALID = "invite_invalid"
    public static let INVITE_EXPIRED = "invite_expired"
    public static let INVITE_USES_INVALID = "invite_uses_invalid"
    public static let INVITE_VALIDITY_INVALID = "invite_validity_invalid"
    public static let LAST_ADMIN = "last_admin"
    public static let SELF_DEMOTE = "self_demote"
    public static let SELF_DELETE = "self_delete"
    public static let UPDATE_PLATFORM_INVALID = "update_platform_invalid"
    public static let UPDATE_CHANNEL_INVALID = "update_channel_invalid"
    public static let UPDATE_VERSION_INVALID = "update_version_invalid"
    public static let UPDATE_URL_INVALID = "update_url_invalid"
    public static let UPDATE_NOTES_TOO_LONG = "update_notes_too_long"
    public static let SETTING_INVALID = "setting_invalid"
    public static let SETUP_CODE_INVALID = "setup_code_invalid"
    public static let SETUP_DONE = "setup_done"
    public static let ADMIN_LOGIN_REQUIRED = "admin_login_required"
    public static let NOTHING_TO_CONFIRM = "nothing_to_confirm"
    public static let SELF_FRIEND = "self_friend"
    public static let SELF_CONNECT = "self_connect"
    public static let NOT_OWN_DEVICE = "not_own_device"
    public static let NOT_GRANTED = "not_granted"
    public static let WEB_NOT_ALLOWED = "web_not_allowed"
    public static let POWER_NOT_GRANTED = "power_not_granted"
    public static let POWER_DISABLED = "power_disabled"
    public static let FILES_DISABLED = "files_disabled"
    public static let PORTS_DISABLED = "ports_disabled"
    public static let CAMERA_DISABLED = "camera_disabled"
    public static let WOL_UNAVAILABLE = "wol_unavailable"
    public static let DEVICE_ONLINE = "device_online"
    public static let NOT_FRIENDS = "not_friends"
    public static let REQUEST_CANCELLED = "request_cancelled"
    public static let SESSION_ENDED = "session_ended"
    public static let FORWARDING_DISABLED = "forwarding_disabled"
    public static let FORWARDING_MODE_NOT_ALLOWED = "forwarding_mode_not_allowed"
    public static let FORWARDING_UNAVAILABLE = "forwarding_unavailable"
    public static let CHAT_FORBIDDEN = "chat_forbidden"
    public static let CHAT_MUTED = "chat_muted"
    public static let CHAT_SLOW_MODE = "chat_slow_mode"
    public static let CHAT_BANNED = "chat_banned"
    public static let CHAT_NOT_FRIENDS = "chat_not_friends"
    public static let CHAT_QUOTA = "chat_quota"
    public static let CHAT_TOO_LARGE = "chat_too_large"
    public static let CHAT_FROZEN = "chat_frozen"
    public static let CHAT_GROUPS_DISABLED = "chat_groups_disabled"
    public static let CHAT_OWNER = "chat_owner"
    public static let CHAT_ROLE_RANK = "chat_role_rank"
    public static let CHAT_PIN_LIMIT = "chat_pin_limit"
    public static let CHAT_CONTENT_INVALID = "chat_content_invalid"
    public static let CHAT_ALREADY_MEMBER = "chat_already_member"
    public static let VOICE_FULL = "voice_full"
    public static let VOICE_NO_FORWARDING = "voice_no_forwarding"
    public static let VOICE_QUOTA = "voice_quota"
    public static let VOICE_NO_KEY = "voice_no_key"
    public static let VOICE_NOT_IN = "voice_not_in"
    public static let CALL_GONE = "call_gone"
    public static let NOT_TRUSTED = "not_trusted"
    public static let NO_ACCESS_CODE = "no_access_code"
    public static let HOST_BUSY = "host_busy"
    public static let HOST_LOCKED = "host_locked"
    public static let HOST_APP_CLOSED = "host_app_closed"
    public static let PAIRING_DECLINED = "pairing_declined"
    public static let PAIRING_RECENTLY_DECLINED = "pairing_recently_declined"
    public static let CODE_LOCKED = "code_locked"
    public static let TIMED_OUT = "timed_out"
    public static let CONNECTION_LOST = "connection_lost"
    public static let SERVER_CERTIFICATE_CHANGED = "server_certificate_changed"
}
public enum ErrorCode: String, CaseIterable, Sendable {
    case `badRequest` = "bad_request"
    case `unauthorized` = "unauthorized"
    case `deviceUnauthorized` = "device_unauthorized"
    case `deviceMismatch` = "device_mismatch"
    case `sessionRevoked` = "session_revoked"
    case `forbidden` = "forbidden"
    case `notFound` = "not_found"
    case `deviceNotFound` = "device_not_found"
    case `deviceOffline` = "device_offline"
    case `hostDisabled` = "host_disabled"
    case `busy` = "busy"
    case `conflict` = "conflict"
    case `assistUnavailable` = "assist_unavailable"
    case `assistCodeRequired` = "assist_code_required"
    case `assistCodeInvalid` = "assist_code_invalid"
    case `userNotFound` = "user_not_found"
    case `alreadyFriends` = "already_friends"
    case `assistRejected` = "assist_rejected"
    case `timeout` = "timeout"
    case `payloadTooLarge` = "payload_too_large"
    case `rateLimited` = "rate_limited"
    case `protocolUnsupported` = "protocol_unsupported"
    case `registrationDisabled` = "registration_disabled"
    case `internal` = "internal"
    case `unavailable` = "unavailable"
    case `setupRequired` = "setup_required"
    case `relayUnavailable` = "relay_unavailable"
    case `network` = "network"
    case `unknown` = "unknown"
}
public enum FppChannels {
    public static let CONTROL = "farwing.control.v2"
    public static let SESSION = "farwing.session.v2"
    public static let BULK = "farwing.bulk.v2"
    public static let TUNNEL = "farwing.tunnel.v2"
    public static let DGRAM = "farwing.dgram.v2"
    public static let ALL = [CONTROL, SESSION, BULK, TUNNEL, DGRAM]
}
public enum FppFlags {
    public static let RESPONSE = 0x01
    public static let ERROR = 0x02
    public static let MORE = 0x04
}
public enum FppFeature {
    public static let INPUT_TEXT = "input.text"
    public static let DISPLAY_CONFIG = "display.config"
    public static let DISPLAY_VIRTUAL = "display.virtual"
    public static let CURSOR_PARTICIPANTS = "cursor.participants"
    public static let CLIPBOARD = "clipboard"
    public static let CLIPBOARD_FILES = "clipboard.files"
    public static let FILES = "files"
    public static let VIDEO_RECOVERY = "video.recovery"
    public static let TOUCH = "touch"
    public static let PEN = "pen"
    public static let ANNOTATION = "annotation"
}
public enum PeerErrorCode {
    public static let UNSUPPORTED = "unsupported"
    public static let BAD_REQUEST = "bad_request"
    public static let FORBIDDEN = "forbidden"
    public static let NOT_FOUND = "not_found"
    public static let BUSY = "busy"
    public static let UNAVAILABLE = "unavailable"
    public static let INTERNAL = "internal"
}
public enum HostEventKind {
    public static let UPDATING = 1
    public static let RESTARTING = 2
    public static let SLEEPING = 3
    public static let SHUTTING_DOWN = 4
    public static let SESSION_SWITCH = 5
    public static let DISPLAY_CHANGING = 6
}
public enum TransferKind {
    public static let FILE = 1
    public static let CLIPBOARD = 2
    public static let DRAG = 3
    public static let DIAGNOSTICS = 4
}
public enum FlowLane {
    public static let BULK = 1
    public static let TUNNEL = 2
}
public enum FrameType: Int32, CaseIterable, Sendable {
    case `hello` = 0x0001
    case `input` = 0x0101
    case `cursor` = 0x0103
    case `touch` = 0x0104
    case `pen` = 0x0105
    case `pointer` = 0x0106
    case `session` = 0x0201
    case `audio` = 0x0202
    case `hostEvent` = 0x0203
    case `clipboard` = 0x0301
    case `file` = 0x0401
    case `transfer` = 0x0402
    case `drag` = 0x0501
    case `annotation` = 0x0601
    case `port` = 0x0701
    case `portDatagram` = 0x0702
    case `diagnostics` = 0x0801
    case `permissions` = 0x0901
    case `participants` = 0x0902
    case `flow` = 0x0A01
}
public enum ApiPath {
    public static let SERVER = "/api/v2/server"
    public static let DEVICE_INIT = "/api/v2/devices/init"
    public static let LOGIN = "/api/v2/auth/login"
    public static let LOGOUT = "/api/v2/auth/logout"
    public static let AUTH_SESSIONS = "/api/v2/auth/sessions"
    public static let ME = "/api/v2/me"
    public static let GUEST_SESSION = "/api/v2/guest/session"
    public static let DEVICES = "/api/v2/devices"
    public static let SELF_POLICY = "/api/v2/devices/self/policy"
    public static let SELF_FRIEND_ACCESS = "/api/v2/devices/self/friend-access"
    public static let SELF_WALLPAPER = "/api/v2/devices/self/wallpaper"
    public static let SELF_WOL = "/api/v2/devices/self/wol"
    public static let PRESENCE_TICKET = "/api/v2/presence/ticket"
    public static let SESSIONS = "/api/v2/sessions"
    public static let ASSIST_JOIN = "/api/v2/assist/join"
    public static let ASSIST_IDENTITY = "/api/v2/assist/identity"
    public static let ASSIST_SAVED = "/api/v2/assist/saved"
    public static let ASSIST_REQUESTS = "/api/v2/assist/requests"
    public static let POWER_RESULTS = "/api/v2/power"
    public static let UPDATES = "/api/v2/updates"
    public static let FRIENDS = "/api/v2/friends"
    public static let FRIEND_REQUESTS = "/api/v2/friends/requests"
    public static let GRANTS = "/api/v2/grants"
    public static let SFU_ROOMS = "/api/v2/sfu/rooms"
    public static let RECORDS = "/api/v2/records"
    public static let RECORD_REPORTS = "/api/v2/records/reports"
    public static let ACCOUNT_EVENTS = "/api/v2/me/events"
    public static let SELF_EVENTS = "/api/v2/devices/self/events"
    public static let NOTICES = "/api/v2/me/notices"
    public static let NOTICES_READ = "/api/v2/me/notices/read"
    public static let NOTICE_SETTINGS = "/api/v2/me/notice-settings"
}
public enum RealtimeType {
    public static let HELLO = "hello"
    public static let PING = "ping"
    public static let PONG = "pong"
    public static let ACK = "ack"
    public static let ERROR = "error"
    public static let RESUME_REFRESH = "resume.refresh"
    public static let BYE = "bye"
    public static let SESSION_START = "session.start"
    public static let SESSION_END = "session.end"
    public static let SESSION_ENDED = "session.ended"
    public static let SESSION_LEAVE = "session.leave"
    public static let RTC_OFFER = "rtc.offer"
    public static let RTC_ANSWER = "rtc.answer"
    public static let RTC_CANDIDATE = "rtc.candidate"
    public static let SESSION_PERMISSIONS = "session.permissions"
    public static let SESSION_RELAYS = "session.relays"
    public static let SESSION_BUDGET = "session.budget"
    public static let DEVICE_CHANGED = "device.changed"
    public static let FRIEND_CHANGED = "friend.changed"
    public static let ASSIST_JOIN = "assist.join"
    public static let ASSIST_ACCEPT = "assist.accept"
    public static let ASSIST_CANCELLED = "assist.cancelled"
    public static let POWER_REQUEST = "power.request"
    public static let WOL_WAKE = "wol.wake"
    public static let SERVER_CHANGED = "server.changed"
    public static let NOTICE = "notice"
    public static let NODES_RTT = "nodes.rtt"
}
public enum RealtimeClose {
    public static let NORMAL = 1000
    public static let SUPERSEDED = 4001
    public static let REVOKED = 4003
    public static let SESSION_ENDED = 4004
    public static let PROTOCOL_ERROR = 4008
    public static let VERSION_UNSUPPORTED = 4009
    public static let RATE_LIMITED = 4029
    public static let INVALID_TICKET = 4401
}
public enum SessionEndReason {
    public static let REPLACED = "replaced"
    public static let HOST_CLOSED = "host_closed"
    public static let HOST_OFFLINE = "host_offline"
    public static let CONTROLLER_LEFT = "controller_left"
    public static let REVOKED = "revoked"
    public static let EXPIRED = "expired"
    public static let MEDIA_FAILED = "media_failed"
    public static let SERVER_SHUTDOWN = "server_shutdown"
    public static let KICKED = "kicked"
    public static let PERMISSION_REVOKED = "permission_revoked"
    public static let IDENTITY_MISMATCH = "identity_mismatch"
    public static let CONNECTION_LOST = "connection_lost"
}
public enum RelayDenied {
    public static let NOT_ALLOWED = "relay_not_allowed"
    public static let QUOTA = "relay_quota"
    public static let BUSY = "relay_busy"
}
public enum IceNetwork {
    public static let RELAY = 1
    public static let ALL = 3
}
public enum DirectType {
    public static let HELLO = "direct.hello"
    public static let AUTH = "direct.auth"
    public static let PAKE = "direct.pake"
    public static let CONFIRM = "direct.confirm"
    public static let AUTHORIZED = "direct.authorized"
    public static let PAIR = "direct.pair"
    public static let PAIR_NONCE = "direct.pair.nonce"
    public static let PAIR_REVEAL = "direct.pair.reveal"
    public static let PAIR_CONFIRM = "direct.pair.confirm"
    public static let PAIRED = "direct.paired"
}
public enum DirectMethod {
    public static let OWN = "own"
    public static let FRIEND = "friend"
    public static let TRUSTED = "trusted"
    public static let ASSIST = "assist"
}
public enum DirectPakeKind {
    public static let ASSIST = "assist"
}
