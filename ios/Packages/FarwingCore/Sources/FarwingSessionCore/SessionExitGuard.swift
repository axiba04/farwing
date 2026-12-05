import Foundation

public enum ExitDecision: Sendable { case hint, disconnect, confirm }
public struct SessionExitGuard: Sendable {
    private var firstBack: Int64?
    public init() {}
    public mutating func back(nowMs: Int64, activeTransfers: Int, lockOnExit: Bool) -> ExitDecision {
        if activeTransfers > 0 || lockOnExit { reset(); return .confirm }
        if let previous = firstBack, nowMs >= previous, nowMs - previous <= 2_000 { reset(); return .disconnect }
        firstBack = nowMs; return .hint
    }
    public mutating func reset() { firstBack = nil }
}
public func exitConfirmationText(activeTransfers: Int, lockOnExit: Bool, backgroundAvailable: Bool = false) -> String {
    var lines: [String] = []
    if activeTransfers > 0 { lines.append("当前有 \(activeTransfers) 个文件正在传输，断开后将中断传输。") }
    if lockOnExit { lines.append("退出后将锁定远端电脑屏幕。") }
    if lockOnExit && activeTransfers > 0 && backgroundAvailable { lines.append("选择后台继续将暂不锁定远端电脑。") }
    return lines.joined(separator: "\n")
}
