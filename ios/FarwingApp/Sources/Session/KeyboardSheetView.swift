import SwiftUI
import UIKit
import FarwingProtocol
import FarwingSessionCore

@MainActor struct KeyboardSheetView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    @State private var tab = 0
    @State private var page = 0
    @State private var sticky = Set<Int>()
    @State private var editing = false
    @State private var combination = ""
    @State private var description = ""
    @State private var selectedModifiers = Set<String>()
    @State private var selectedMain: String?
    private var tablet: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var variant: PcKeyboardVariant { pcKeyboardVariant(width: size.width, height: size.height, tablet: tablet) }
    private var pages: [PcKeyboardPage] { PcKeyboard.pages(variant) }
    var body: some View {
        VStack(spacing: 8) {
            Capsule().fill(Color.white.opacity(0.35)).frame(width: 34, height: 4).padding(8).frame(maxWidth: .infinity).contentShape(Rectangle()).gesture(DragGesture().onEnded { if $0.translation.height > 35 { clear(); model.setPanel(.none) } }).accessibilityLabel("下滑收起键盘")
            HStack { Text("远控键盘").font(.headline); Spacer(); Button { clear(); model.setPanel(.none) } label: { Image(systemName: "xmark") }.accessibilityLabel("关闭键盘") }
            SessionSegments(labels: ["输入法", "组合键", "全键盘"], selected: tab, height: 34) { tab = $0 }.clipShape(Capsule())
            if !sticky.isEmpty { HStack { Text(combinationStatus(sticky)).font(.system(size: 11)); Spacer(); Button("清除", action: clear).font(.caption) }.padding(7).background(Color.blue.opacity(0.2)).clipShape(Capsule()) }
            if tab == 0 { ime }
            else { ScrollView { if tab == 1 { shortcuts } else { pc } } }
        }.padding(12).background(SessionStyle.panel).cornerRadius(16).foregroundColor(.white).colorScheme(.dark)
            .onChange(of: tab) { _ in clear() }.onChange(of: variant) { _ in clear(); page = min(page, pages.count-1) }
            .onChange(of: model.hasControl) { enabled in if !enabled { clear() } }.onDisappear(perform: clear)
    }
    private var ime: some View {
        VStack(spacing: 8) {
            RemoteImeInput(text: sendText, control: sendControl).frame(height: 38).background(Color.white.opacity(0.08)).cornerRadius(8).accessibilityLabel("输入文字发送到远端")
            HStack {
                Button("退格") { sendControl(.backspace) }; Spacer()
                Button("删除") { sendControl(.forwardDelete) }; Spacer()
                Button("空格") { sendText(" ") }; Spacer()
                Button("回车") { sendControl(.enter) }; Spacer()
                Button("粘贴") { if let text = UIPasteboard.general.string { sendText(text) } }
            }.font(.caption).buttonStyle(.bordered)
        }
    }
    private var shortcuts: some View {
        VStack(spacing: 12) {
            HStack { Text("快捷组合").font(.caption); Spacer(); Button(editing ? "完成编辑" : "自定义") { editing.toggle() } }
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: tablet ? 4 : 3), spacing: 6) {
                    ForEach(Array(model.repository.preferences.shortcuts.enumerated()), id: \.offset) { index, shortcut in
                        VStack(spacing: 3) {
                            Button { if let keys = SessionShortcuts.keys(shortcut.combination) { sendShortcut(keys) } } label: { VStack(spacing: 3) { Text(shortcut.combination).font(.system(size: 12, weight: .medium)); if !shortcut.description.isEmpty { Text(shortcut.description).font(.system(size: 10)).foregroundColor(.gray) } }.frame(maxWidth: .infinity, minHeight: 38).background(Color.white.opacity(0.08)).cornerRadius(7) }
                            if editing { HStack { Button("↑") { move(index, -1) }.disabled(index == 0); Button("↓") { move(index, 1) }.disabled(index+1 == model.repository.preferences.shortcuts.count); Button("删除", role: .destructive) { model.run { try model.repository.updatePreferences { $0.shortcuts.remove(at: index) } } } }.font(.caption) }
                        }
                    }
                }
            }.frame(maxHeight: CGFloat(tablet ? 4 : 3) * (editing ? 66 : 46))
            if editing { editor }
        }
    }
    private var editor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("点选构造或直接编辑组合键").font(.caption).foregroundColor(.gray)
            HStack { ForEach(["Ctrl","Alt","Shift","Win"], id: \.self) { name in Button(name) { if !selectedModifiers.insert(name).inserted { selectedModifiers.remove(name) }; compose() }.buttonStyle(.bordered).tint(selectedModifiers.contains(name) ? .blue : .gray) } }
            ScrollView(.horizontal) { HStack { ForEach(["C","V","X","Z","A","S","Tab","Esc","Del","Enter","Space","F4","F5","F11","PrintScreen"], id: \.self) { name in Button(name) { selectedMain = name; compose() }.buttonStyle(.bordered).tint(selectedMain == name ? .blue : .gray) } } }.font(.caption)
            TextField("Ctrl+Shift+S", text: $combination).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
            HStack { TextField("备注（可选）", text: $description).textFieldStyle(.roundedBorder); Button("添加") { model.run { let next = try SessionShortcuts.add(model.repository.preferences.shortcuts, combination: combination, description: description); try model.repository.updatePreferences { $0.shortcuts = next }; combination = ""; description = ""; selectedModifiers = []; selectedMain = nil } }.disabled(SessionShortcuts.keys(combination) == nil) }
        }
    }
    private var pc: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) { ForEach(PcKeyboard.modifiers(variant)) { key in keyView(key) } }
            let selected = pages[min(page, pages.count-1)]
            ForEach(Array(selected.rows.enumerated()), id: \.offset) { _, keys in
                GeometryReader { row in
                    HStack(spacing: 3) {
                        ForEach(keys) { key in keyView(key).frame(width: max(10, (row.size.width - CGFloat(keys.count-1)*3) * CGFloat(key.weight / keys.reduce(0) { $0 + $1.weight }))) }
                    }
                }.frame(height: tablet ? 36 : 31)
            }
            HStack { ForEach(Array(pages.enumerated()), id: \.offset) { index, value in Button(value.title) { clear(); page = index }.font(.caption).frame(maxWidth: .infinity).padding(7).background(page == index ? Color.blue.opacity(0.3) : Color.white.opacity(0.05)).cornerRadius(7) } }
        }.simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { value in if abs(value.translation.width) > abs(value.translation.height) { clear(); page = (page + 1) % pages.count } })
    }
    private func keyView(_ key: PcKey) -> some View {
        let modifier = (0xe0...0xe7).contains(key.usage)
        return PcKeyCap(key: key, selected: sticky.contains(key.usage), down: {
            guard model.hasControl else { return }
            if modifier { let active = !sticky.contains(key.usage); if active { sticky.insert(key.usage) } else { sticky.remove(key.usage) }; let usage = HidKeyMap.keyboard(key.usage); model.inputQueue.send { try await $0.key(owner: "pc-sticky", usage: usage, down: active) } }
            else { let usage = HidKeyMap.keyboard(key.usage); model.inputQueue.send { try await $0.key(owner: "pc-key", usage: usage, down: true) } }
        }, up: { if !modifier { let usage = HidKeyMap.keyboard(key.usage); model.inputQueue.send { try await $0.key(owner: "pc-key", usage: usage, down: false) } } })
    }
    private func sendShortcut(_ keys: [Int]) { guard model.hasControl else { return }; UIImpactFeedbackGenerator(style: .light).impactOccurred(); let usages = keys.map(HidKeyMap.keyboard); model.inputQueue.send { try await $0.shortcut(usages) } }
    private func clear() { let keys = sticky.sorted().reversed().map(HidKeyMap.keyboard); sticky.removeAll(); model.inputQueue.send { input in for key in keys { try await input.key(owner: "pc-sticky", usage: key, down: false) } } }
    private func compose() { combination = composeShortcut(modifiers: selectedModifiers, mainKey: selectedMain) }
    private func move(_ index: Int, _ step: Int) { model.run { try model.repository.updatePreferences { $0.shortcuts = SessionShortcuts.move($0.shortcuts, from: index, by: step) } } }
    private func sendText(_ text: String) {
        guard model.hasControl, !text.isEmpty else { return }
        let native = model.session.peer.features.contains(FppFeature.INPUT_TEXT), clipboard = model.session.clipboard, permitted = model.session.peer.permissions.contains(Caps.CLIPBOARD)
        model.inputQueue.send { input in
            if native { _ = try await input.text(text); return }
            if text.count <= 512, let strokes = legacyHidText(text) { for stroke in strokes { try await input.shortcut((stroke.shift ? [HidKeyMap.keyboard(0xe1)] : []) + [HidKeyMap.keyboard(stroke.key)]) }; return }
            guard permitted, let offer = try await clipboard.offerForIme(text) else { throw AppFailure("旧宿主输入此文字需要剪贴板权限") }
            try await withTaskCancellationHandler(operation: { try await offer.fetched.value }, onCancel: { offer.fetched.cancel() })
            try Task.checkCancellation(); try await input.shortcut([HidKeyMap.keyboard(0xe0), HidKeyMap.keyboard(0x19)])
        }
    }
    private func sendControl(_ kind: Fpp.TextControlKind) {
        guard model.hasControl else { return }
        let native = model.session.peer.features.contains(FppFeature.INPUT_TEXT)
        model.inputQueue.send { input in if native { _ = try await input.textControl(kind) } else { try await input.shortcut([HidKeyMap.keyboard(kind == .backspace ? 0x2a : kind == .forwardDelete ? 0x4c : 0x28)]) } }
    }
}

@MainActor private struct PcKeyCap: View {
    let key: PcKey
    let selected: Bool
    let down: () -> Void
    let up: () -> Void
    @State private var pressed = false
    var body: some View { Text(key.label).font(.system(size: 11)).lineLimit(1).minimumScaleFactor(0.65).frame(maxWidth: .infinity, minHeight: 30).background(selected || pressed ? Color.blue.opacity(0.65) : Color.white.opacity(0.12)).cornerRadius(5).contentShape(Rectangle()).gesture(DragGesture(minimumDistance: 0).onChanged { _ in if !pressed { pressed = true; UIImpactFeedbackGenerator(style: .light).impactOccurred(); down() } }.onEnded { _ in release() }).onDisappear(perform: release).accessibilityLabel(key.label) }
    private func release() { if pressed { pressed = false; up() } }
}

@MainActor private struct RemoteImeInput: UIViewRepresentable {
    let text: (String) -> Void
    let control: (Fpp.TextControlKind) -> Void
    func makeUIView(context: Context) -> RemoteImeTextView {
        let view = RemoteImeTextView(); view.backgroundColor = .clear; view.textColor = .white; view.font = .systemFont(ofSize: 15)
        view.autocorrectionType = .no; view.autocapitalizationType = .none; view.smartQuotesType = .no; view.smartDashesType = .no
        view.onText = text; view.onControl = control; DispatchQueue.main.async { view.becomeFirstResponder() }; return view
    }
    func updateUIView(_ view: RemoteImeTextView, context: Context) { view.onText = text; view.onControl = control }
    static func dismantleUIView(_ view: RemoteImeTextView, coordinator: ()) { view.onText = { _ in }; view.onControl = { _ in }; view.resignFirstResponder() }
}
@MainActor private final class RemoteImeTextView: UITextView, UITextViewDelegate {
    var onText: (String) -> Void = { _ in }
    var onControl: (Fpp.TextControlKind) -> Void = { _ in }
    init() { super.init(frame: .zero, textContainer: nil); delegate = self }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func textViewDidChange(_ textView: UITextView) { commit() }
    override func unmarkText() { super.unmarkText(); commit() }
    override func deleteBackward() { if markedTextRange == nil && !hasText { onControl(.backspace) } else { super.deleteBackward() } }
    private func commit() { guard markedTextRange == nil, let value = text, !value.isEmpty else { return }; text = ""; onText(value) }
}
