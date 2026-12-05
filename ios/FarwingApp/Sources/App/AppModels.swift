import Foundation
import FarwingProtocol
import FarwingNetwork

enum StartupRoute: Equatable { case server, login, home }
func startupRoute(_ preferences: AppPreferences) -> StartupRoute {
    if preferences.lanOnly { return .home }
    if preferences.server == nil { return .server }
    return preferences.credentials.token() == nil ? .login : .home
}
func assistDigits(_ value: String) -> String { String(value.filter { $0 >= "0" && $0 <= "9" }.prefix(9)) }
func formatAssistId(_ value: String) -> String {
    let digits = Array(assistDigits(value))
    return stride(from: 0, to: digits.count, by: 3).map { String(digits[$0..<min($0 + 3, digits.count)]) }.joined(separator: " ")
}
func mergeKnownHosts(_ old: [KnownLanHost], _ received: [KnownLanHost]) -> [KnownLanHost] {
    var seen = Set<String>()
    return Array((received + old).filter { seen.insert($0.deviceId).inserted }.sorted { $0.seenAt > $1.seenAt }.prefix(100))
}
func directAddress(_ text: String) throws -> String {
    var address = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if address.hasPrefix("["), address.hasSuffix("]") { address.removeFirst(); address.removeLast() }
    guard !address.isEmpty, address.count <= 253, !address.contains(where: { $0.isWhitespace || "/?#@[]".contains($0) }),
          !address.contains(":") || address.filter({ $0 == ":" }).count >= 2 else { throw AppFailure("请输入有效的主机地址") }
    return address
}
func directPort(_ text: String) throws -> Int {
    if text.isEmpty { return 28890 }
    guard let port = Int(text), (1...65535).contains(port) else { throw AppFailure("端口应为 1–65535") }; return port
}
struct AppFailure: LocalizedError, Sendable {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
func userMessage(_ error: Error) -> String {
    if let failure = error as? AppFailure { return failure.message }
    if let api = error as? FarwingApiException {
        switch api.error.code {
        case ErrorCode.unauthorized.rawValue, ErrorCode.sessionRevoked.rawValue, ErrorCode.deviceMismatch.rawValue: return "登录已失效，请重新登录"
        case ErrorCode.forbidden.rawValue: return "没有此操作的权限"
        case ErrorCode.deviceOffline.rawValue: return "设备当前离线"
        case ErrorCode.assistCodeInvalid.rawValue: return "访问码不正确"
        case ErrorCode.assistRejected.rawValue: return "对方已拒绝连接"
        default: return "服务器未能完成请求（\(api.error.code)）"
        }
    }
    if let url = error as? URLError {
        if [.serverCertificateUntrusted, .serverCertificateHasBadDate, .secureConnectionFailed].contains(url.code) { return "证书校验失败，请核对服务器证书设置" }
        return "网络连接失败，请检查网络后重试"
    }
    if error is KeychainFailure { return "无法读取安全存储，请解锁设备后重试" }
    return "操作未完成，请检查连接后重试"
}
extension API.Device {
    var displayName: String { alias.isEmpty ? deviceId : alias }
    var online: Bool { status == "online" }
}
extension API.UserSummary { var label: String { !nickname.isEmpty ? nickname : (!username.isEmpty ? username : userId) } }
extension API.RecordParty { var label: String { [name, nickname, username, deviceId].first { !$0.isEmpty } ?? "未知设备" } }
enum DeviceTool: String, CaseIterable, Identifiable {
    case files = "FILES", view = "VIEW", audio = "AUDIO", wake = "WAKE", reboot = "REBOOT", shutdown = "SHUTDOWN"
    var id: String { rawValue }
    var title: String { switch self { case .files: return "文件传输"; case .view: return "观看屏幕"; case .audio: return "桌面音频"; case .wake: return "远程开机"; case .reboot: return "重启"; case .shutdown: return "关机" } }
    var symbol: String { switch self { case .files: return "folder"; case .view: return "display"; case .audio: return "speaker.wave.2"; case .wake: return "power"; case .reboot: return "arrow.clockwise"; case .shutdown: return "power.circle" } }
    var capability: String { switch self { case .files: return Caps.FILES; case .view: return Caps.VIEW; case .audio: return Caps.AUDIO; default: return Caps.POWER } }
}
func orderedTools(_ saved: [String]) -> [DeviceTool] {
    var seen = Set<String>()
    return (saved.compactMap(DeviceTool.init(rawValue:)) + DeviceTool.allCases).filter { seen.insert($0.rawValue).inserted }
}
