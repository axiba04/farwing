import SwiftUI
import FarwingSessionCore

@MainActor struct SessionConfirmDialog: View {
    @ObservedObject var model: SessionViewModel
    @ObservedObject var transfers: SessionTransferManager
    var body: some View {
        if let confirmation = model.confirmation {
            ZStack {
                Color.black.opacity(0.5).ignoresSafeArea().onTapGesture { model.cancelConfirmation() }
                VStack(alignment: .leading, spacing: 20) {
                    Text(title(confirmation)).font(.system(size: 19, weight: .semibold))
                    Text(detail(confirmation)).font(.system(size: 14)).foregroundColor(.white.opacity(0.75)).fixedSize(horizontal: false, vertical: true)
                    if confirmation == .disconnect && transfers.activeCount > 0 { Button("后台继续") { model.ask(.background) }.frame(maxWidth: .infinity).padding(10).background(Color.white.opacity(0.08)).cornerRadius(10) }
                    HStack(spacing: 12) {
                        Button(confirmation == .disconnect ? "继续使用" : "取消") { model.cancelConfirmation() }.frame(maxWidth: .infinity)
                        Button(confirmTitle(confirmation)) { model.confirm() }.frame(maxWidth: .infinity).padding(.vertical, 12).background(confirmation == .background ? Color.blue : Color(red: 0.9, green: 0.24, blue: 0.14)).cornerRadius(10)
                    }.buttonStyle(.plain)
                }.padding(24).frame(maxWidth: 360).background(SessionStyle.dialog).cornerRadius(18).padding(24).foregroundColor(.white)
            }.accessibilityElement(children: .contain)
        }
    }
    private func title(_ value: SessionConfirmation) -> String { switch value { case .disconnect: return "确认断开远程连接？"; case .background: return "后台继续传输？"; case .reboot: return "重启远端电脑？"; case .shutdown: return "关闭远端电脑？"; case .exclusive: return "使用超级屏？"; case .removeDisplay: return "删除虚拟显示器？" } }
    private func confirmTitle(_ value: SessionConfirmation) -> String { switch value { case .disconnect: return "断开连接"; case .background: return "后台继续"; case .reboot: return "重启"; case .shutdown: return "关机"; default: return "确认" } }
    private func detail(_ value: SessionConfirmation) -> String {
        switch value {
        case .disconnect: let detail = exitConfirmationText(activeTransfers: transfers.activeCount, lockOnExit: model.preferences.lockOnExit, backgroundAvailable: true); return detail.isEmpty ? "将结束当前远控会话。" : detail
        case .background: return "返回 Farwing 首页，文件继续传输，暂不锁定远端电脑。切换到其他 App 后，iOS 仅允许有限的后台运行时间，时间结束会暂停传输；回到 Farwing 可继续。"
        case .reboot, .shutdown: return "远端正在进行的工作可能中断，远控连接也会断开。请确认已保存文件。"
        case .exclusive: return "将切换到独立虚拟屏并关闭被控端物理屏。退出超级屏后可恢复。"
        case .removeDisplay: return "虚拟屏上的窗口可能移动到其他显示器。"
        }
    }
}
