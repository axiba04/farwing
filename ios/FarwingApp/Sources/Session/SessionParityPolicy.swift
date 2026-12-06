import Foundation
import CoreGraphics
import SwiftUI
import FarwingProtocol
import FarwingSessionCore

enum SessionToolbarPlacement: Equatable { case none, bottom(CGFloat), trailing(CGFloat) }

func sessionToolbarPlacement(state: SessionToolbarState, panel: SessionPanel, pipActive: Bool, size: CGSize, tablet: Bool, safeArea: EdgeInsets) -> SessionToolbarPlacement {
    guard state == .expanded, panel == .none || panel == .controls, !pipActive else { return .none }
    if size.width > size.height { return .trailing((tablet ? 72 : 64) + safeArea.trailing) }
    return .bottom(60 + safeArea.bottom)
}

func sessionToolbarReservedInsets(_ placement: SessionToolbarPlacement) -> EdgeInsets {
    switch placement {
    case .none: return EdgeInsets()
    case .bottom(let height): return EdgeInsets(top: 0, leading: 0, bottom: height, trailing: 0)
    case .trailing(let width): return EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: width)
    }
}

enum DrawerPage: String, CaseIterable {
    case home = "操作", display = "显示", resolution = "分辨率", scale = "缩放", superScreen = "超级屏", virtualDisplay = "新建虚拟屏", removeVirtual = "删除虚拟屏"
    case security = "安全", participants = "参与者与权限", peripherals = "外设", keyboard = "键盘", mouse = "鼠标", more = "更多", network = "网络状态", toolbar = "自动隐藏工具栏", advanced = "高级选项", guide = "操控指南", system = "系统快捷操作"
}
struct SessionControlNavigation {
    private(set) var pages: [DrawerPage] = []
    var page: DrawerPage { pages.last ?? .home }
    mutating func open(_ page: DrawerPage) { if page != self.page { pages.append(page) } }
    @discardableResult mutating func back() -> Bool { pages.popLast() != nil }
    mutating func reset() { pages.removeAll() }
}
func tabletTouchSubtitle(enabled: Bool, hostSupportsTouch: Bool, controlReady: Bool) -> String {
    if controlReady && !hostSupportsTouch { return enabled ? "当前主机不支持原生多点触控，已自动降级为单指鼠标" : "当前主机不支持原生多点触控（已关闭，使用单指鼠标）" }
    return "支持多点触控，适合触屏游戏与平板操作"
}
func frameRateCapNotice(fps: Int, maxRefreshHz: Float) -> String? {
    guard maxRefreshHz.isFinite, maxRefreshHz > 0, maxRefreshHz < Float(Int32.max), fps > Int(maxRefreshHz.rounded()) else { return nil }
    return "主机 \(fps) 帧 / 屏幕最高 \(Int(maxRefreshHz.rounded())) Hz"
}
func displaySummaryLabel(fps: Int, maxRefreshHz: Float, qualityLabel: String) -> String {
    frameRateCapNotice(fps: fps, maxRefreshHz: maxRefreshHz) == nil ? "\(fps)帧 · \(qualityLabel)" : "主机 \(fps) / 屏幕 \(Int(maxRefreshHz.rounded())) · \(qualityLabel)"
}
func trafficLabel(_ mb: Double) -> String { "使用流量时，预估消耗：\(metric(mb, unit: "", decimals: 1)) MB/分钟" }
func availableVideoCodecs(local: [SessionJSON.Codec], limits: [Int32]) -> [Int32] {
    [Fpp.Codec.unspecified.rawValue] + [Fpp.Codec.h264, .av1].filter { codec in local.contains(codec == .h264 ? .h264 : .av1) && (limits.isEmpty || limits.contains(codec.rawValue)) }.map(\.rawValue)
}
func videoConfigurationAllowed(permissions: Set<String>) -> Bool { permissions.contains(Caps.VIEW) }
func videoGeometrySize(decoded: CGSize?, screen: Fpp.Display?) -> CGSize {
    if let decoded, decoded.width.isFinite, decoded.height.isFinite, decoded.width > 0, decoded.height > 0 { return decoded }
    if let screen, screen.width > 0, screen.height > 0 { return CGSize(width: CGFloat(screen.width), height: CGFloat(screen.height)) }
    return CGSize(width: 1920, height: 1080)
}
func keyboardOverlap(frame: CGRect, container: CGRect) -> CGFloat {
    let overlap = frame.intersection(container)
    // Floating iPad keyboards do not cover the bottom edge and must not shrink the entire stage.
    guard !overlap.isNull, overlap.width > 0, frame.maxY >= container.maxY - 1 else { return 0 }
    return max(0, overlap.height)
}
