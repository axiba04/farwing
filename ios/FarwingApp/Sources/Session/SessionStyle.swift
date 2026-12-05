import SwiftUI
import FarwingProtocol
import FarwingSessionCore

enum SessionStyle {
    static let blue = color(0xFF3A7BFC)
    static let panel = Color(red: 20/255, green: 24/255, blue: 31/255).opacity(0.95)
    static let toolbar = Color(red: 20/255, green: 24/255, blue: 31/255).opacity(0.88)
    static let hud = Color(red: 20/255, green: 24/255, blue: 31/255).opacity(0.72)
    static let dialog = Color(red: 30/255, green: 34/255, blue: 43/255)
    static func color(_ argb: UInt32) -> Color { Color(red: Double((argb >> 16) & 255)/255, green: Double((argb >> 8) & 255)/255, blue: Double(argb & 255)/255, opacity: Double(argb >> 24)/255) }
    static func severity(_ value: QosSeverity) -> Color { color(hudColor(value)) }
}
@MainActor struct SessionSegments: View {
    let labels: [String]
    let selected: Int
    var enabled = true
    var height: CGFloat = 46
    let select: (Int) -> Void
    var body: some View {
        HStack(spacing: 3) { ForEach(labels.indices, id: \.self) { index in
            Button { select(index) } label: { Text(labels[index]).font(.system(size: 12, weight: .medium)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7).frame(maxWidth: .infinity).frame(height: height).background(selected == index ? SessionStyle.blue : Color.white.opacity(0.08)).cornerRadius(8) }
                .buttonStyle(.plain).accessibilityAddTraits(selected == index ? .isSelected : [])
        } }.padding(3).background(Color.black.opacity(0.15)).cornerRadius(11).disabled(!enabled).opacity(enabled ? 1 : 0.45)
    }
}
@MainActor struct SessionNavigationRow: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var enabled = true
    var selected = false
    var arrow = true
    let action: () -> Void
    var body: some View {
        Button(action: action) { HStack(spacing: 10) {
            if let icon { Image(systemName: icon).frame(width: 24) }
            Text(title); Spacer(minLength: 6)
            if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundColor(.white.opacity(0.55)).multilineTextAlignment(.trailing) }
            if arrow { Image(systemName: "chevron.right").font(.system(size: 11)).foregroundColor(.gray) }
            else if selected { Image(systemName: "checkmark").foregroundColor(SessionStyle.blue) }
        }.font(.system(size: 14)).frame(minHeight: 34).padding(.horizontal, 4).contentShape(Rectangle()) }.buttonStyle(.plain).foregroundColor(selected ? SessionStyle.blue : .white).disabled(!enabled).opacity(enabled ? 1 : 0.45)
    }
}
@MainActor struct SessionToggle: View {
    let title: String
    @Binding var value: Bool
    var enabled = true
    var subtitle: String? = nil
    var body: some View {
        Toggle(isOn: $value) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.system(size: 14))
                if let subtitle { Text(subtitle).font(.system(size: 11)).foregroundColor(.white.opacity(0.5)).fixedSize(horizontal: false, vertical: true) }
            }
        }.tint(SessionStyle.blue).disabled(!enabled).opacity(enabled ? 1 : 0.45)
    }
}
@MainActor struct SessionCard<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View { VStack(alignment: .leading, spacing: 14, content: content).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Color.white.opacity(0.06)).cornerRadius(12) }
}
@MainActor struct SessionAction: View {
    let title: String
    var icon = "chevron.right"
    var enabled = true
    let action: () -> Void
    var body: some View { Button(action: action) { HStack { Text(title).multilineTextAlignment(.leading); Spacer(); Image(systemName: icon) }.frame(minHeight: 30).contentShape(Rectangle()) }.buttonStyle(.plain).disabled(!enabled).opacity(enabled ? 1 : 0.4) }
}
func zoomCapsuleLabel(_ zoom: Float) -> String { String(format: "%.1f× · 复位", locale: Locale(identifier: "en_US_POSIX"), zoom) }
func zoomCapsuleVisible(_ zoom: Float) -> Bool { zoom.isFinite && zoom > 1.01 }
func screenTitle(_ screen: Fpp.Display) -> String { screen.name.isEmpty ? "屏幕 \(screen.id + 1)" : screen.name }
func remoteEntryPath(_ entry: Fpp.FileEntry, directory: String) -> String {
    if !entry.path.isEmpty { return entry.path }
    if directory.isEmpty { return entry.name }
    // Preserve leading separators (POSIX roots / UNC shares) and the host's separator style.
    if directory.hasSuffix("/") || directory.hasSuffix("\\") { return directory + entry.name }
    return directory + (directory.contains("\\") ? "\\" : "/") + entry.name
}
enum SessionPanel: Equatable { case none, controls, keyboard, files, annotations }
enum SessionConfirmation: Equatable { case disconnect, background, reboot, shutdown, exclusive(UInt32, UInt32), removeDisplay(Int32) }
enum DualTouchIntent: Equatable { case pending, pinch, pan, remote }
enum ThreeFingerAction: Equatable { case none, keyboard, nextScreen, previousScreen }
func threeFingerAction(delta: CGSize, cancelled: Bool) -> ThreeFingerAction {
    guard !cancelled else { return .none }
    if abs(delta.width) > 50 && abs(delta.width) > abs(delta.height) { return delta.width > 0 ? .nextScreen : .previousScreen }
    return hypot(delta.width, delta.height) < 20 ? .keyboard : .none
}
func dualTouchIntent(spanChange: CGFloat, movement: CGFloat, zoomed: Bool, enabled: Bool) -> DualTouchIntent {
    if enabled && abs(spanChange) > 10 && abs(spanChange) > movement { return .pinch }
    if movement > 8 { return enabled && zoomed ? .pan : .remote }; return .pending
}
