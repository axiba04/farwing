import SwiftUI

@MainActor struct Page<Content: View>: View {
    let maxWidth: CGFloat
    let glow: Bool
    @ViewBuilder let content: () -> Content
    init(maxWidth: CGFloat = 760, glow: Bool = false, @ViewBuilder content: @escaping () -> Content) { self.maxWidth = maxWidth; self.glow = glow; self.content = content }
    var body: some View {
        ScrollView { VStack(alignment: .leading, spacing: 16, content: content).padding(16).frame(maxWidth: maxWidth).frame(maxWidth: .infinity) }
            .background { ZStack { FarwingTheme.background; if glow { RadialGradient(colors: [FarwingTheme.primary.opacity(0.16), Color.white.opacity(0.04), .clear], center: .topLeading, startRadius: 0, endRadius: 550) } }.ignoresSafeArea() }.foregroundColor(FarwingTheme.text)
    }
}
@MainActor struct SoftCard<Content: View>: View {
    var padding: CGFloat = 0
    @ViewBuilder let content: () -> Content
    var body: some View { VStack(alignment: .leading, spacing: 0, content: content).padding(padding).frame(maxWidth: .infinity, alignment: .leading).background(FarwingTheme.card).clipShape(RoundedRectangle(cornerRadius: 12)) }
}
@MainActor struct SoftTextField: View {
    let title: String
    @Binding var text: String
    var secure = false
    var keyboard: UIKeyboardType = .default
    var body: some View {
        Group { if secure { SecureField(title, text: $text) } else { TextField(title, text: $text).keyboardType(keyboard) } }
            .textInputAutocapitalization(.never).autocorrectionDisabled().padding(14).background(FarwingTheme.field).clipShape(RoundedRectangle(cornerRadius: 8)).accessibilityLabel(title)
    }
}
@MainActor struct StatusBadge: View {
    let online: Bool
    var body: some View { Text(online ? "在线" : "离线").font(.system(size: 11, weight: .medium)).foregroundColor(online ? FarwingTheme.primary : FarwingTheme.secondary).padding(.horizontal, 8).padding(.vertical, 4).background((online ? FarwingTheme.primary : FarwingTheme.secondary).opacity(0.09)).clipShape(Capsule()) }
}
@MainActor struct AddEntryCard: View {
    let title: String
    let action: () -> Void
    var body: some View { Button(action: action) { Label(title, systemImage: "plus").frame(maxWidth: .infinity).padding(22).foregroundColor(FarwingTheme.secondary).background(FarwingTheme.card).overlay(RoundedRectangle(cornerRadius: 12).stroke(FarwingTheme.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))) }.buttonStyle(.plain) }
}
@MainActor struct EmptyPanel: View {
    let title: String
    var detail = ""
    var symbol = "display"
    var body: some View { VStack(spacing: 12) { Image(systemName: symbol).font(.system(size: 38)).foregroundColor(FarwingTheme.secondary.opacity(0.5)); Text(title).font(.headline); Text(detail).font(.subheadline).foregroundColor(FarwingTheme.secondary).multilineTextAlignment(.center) }.padding(.vertical, 44).padding(.horizontal, 16).frame(maxWidth: .infinity) }
}
@MainActor struct InfoRow: View {
    let title: String
    var symbol: String? = nil
    var subtitle: String? = nil
    var enabled = true
    var chevron = true
    var body: some View {
        HStack(spacing: 13) {
            if let symbol { Image(systemName: symbol).font(.system(size: 21)).frame(width: 28).foregroundColor(enabled ? FarwingTheme.primary : FarwingTheme.secondary.opacity(0.5)) }
            VStack(alignment: .leading, spacing: 5) { Text(title).font(.system(size: 16)); if let subtitle, !subtitle.isEmpty { Text(subtitle).font(.system(size: 12)).foregroundColor(FarwingTheme.secondary) } }
            Spacer(minLength: 8); if chevron { Image(systemName: "chevron.right").font(.system(size: 12)).foregroundColor(FarwingTheme.secondary.opacity(0.5)) }
        }.padding(16).frame(minHeight: 56).foregroundColor(enabled ? FarwingTheme.text : FarwingTheme.secondary).contentShape(Rectangle())
    }
}
@MainActor struct PrimaryAction: View {
    let title: String
    var enabled = true
    let action: () -> Void
    var body: some View { Button(action: action) { Text(title).font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity).padding(.vertical, 14) }.buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle(radius: 9)).disabled(!enabled) }
}
@MainActor struct SubpageStyle: ViewModifier {
    let title: String
    func body(content: Content) -> some View { content.navigationTitle(title).navigationBarTitleDisplayMode(.inline).toolbar(.visible, for: .navigationBar).toolbarBackground(FarwingTheme.background, for: .navigationBar).toolbarBackground(.visible, for: .navigationBar) }
}
extension View { @MainActor func subpage(_ title: String) -> some View { modifier(SubpageStyle(title: title)) } }
func dateLabel(_ seconds: Int64) -> String {
    guard seconds > 0 else { return "" }; return Date(timeIntervalSince1970: Double(seconds)).formatted(.dateTime.year().month().day().hour().minute())
}
@MainActor struct EntrySheet: View {
    let title: String
    @State var value: String
    let save: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View { NavigationStack { Page { SoftTextField(title: title, text: $value); PrimaryAction(title: "保存", enabled: !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { save(value); dismiss() } }.subpage(title).toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } } }.presentationDetents([.medium, .large]) }
}
