import SwiftUI
import UIKit
import FarwingProtocol
import FarwingSessionCore

@MainActor struct KeyboardSheetView: View {
    @ObservedObject var model: SessionViewModel
    let size: CGSize
    @State private var tab = 0
    @State private var page = 0
    @State private var combo = CombinationKeyState()
    @State private var editing = false
    @State private var combination = ""
    @State private var description = ""
    @State private var selectedModifiers = Set<String>()
    @State private var selectedMain: String?

    private static let quickMainKeys = ["C", "V", "X", "Z", "A", "S", "Tab", "Esc", "Del", "Enter", "Space", "F4", "F5", "F11", "PrtScr"]
    private static let tabTitles = ["输入法", "快捷键", "电脑键盘"]

    private var tablet: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var variant: PcKeyboardVariant { pcKeyboardVariant(width: size.width, height: size.height, tablet: tablet) }
    private var pages: [PcKeyboardPage] { PcKeyboard.pages(variant, macHost: model.isMacHost) }
    private var hasExternalKeyboard: Bool { !model.peripherals.keyboards.isEmpty }
    private var wantsSoftIme: Bool { tab == 0 && !hasExternalKeyboard }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            if tab == 0 {
                if hasExternalKeyboard {
                    externalKeyboardPlaceholder
                }
            } else if tab == 1 {
                shortcutsBody
            } else {
                pcKeyboardBody
            }
        }
        .background(
            RemoteImeInput(active: wantsSoftIme, text: sendText, control: sendControl)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
        )
        .background(SessionStyle.color(0xFF242932))
        .foregroundColor(.white)
        .colorScheme(.dark)
        .onChange(of: tab) { _ in clearSticky(); editing = false }
        .onChange(of: variant) { _ in clearSticky(); page = min(page, pages.count - 1) }
        .onChange(of: model.hasControl) { enabled in if !enabled { clearSticky() } }
        .onDisappear { clearSticky() }
    }

    private var headerBar: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: 34, height: 38)
            ForEach(Array(Self.tabTitles.enumerated()), id: \.offset) { index, title in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    tab = index
                } label: {
                    VStack(spacing: 3) {
                        Spacer(minLength: 0)
                        Text(title)
                            .font(.system(size: 14, weight: tab == index ? .semibold : .regular))
                            .foregroundColor(tab == index ? SessionStyle.color(0xFF6CA5FF) : .white.opacity(0.88))
                        Capsule()
                            .fill(tab == index ? SessionStyle.blue : Color.clear)
                            .frame(width: 26, height: 3)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
            Button {
                clearSticky()
                model.setPanel(.none)
            } label: {
                ZStack {
                    Circle().fill(Color.white).frame(width: 24, height: 24)
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(SessionStyle.color(0xFF2B303A))
                }
                .frame(width: 34, height: 38)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭键盘")
        }
        .frame(height: 38)
        .background(SessionStyle.color(0xFF2B303A))
        .overlay(Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5), alignment: .bottom)
        .simultaneousGesture(DragGesture(minimumDistance: 16).onEnded { value in
            if value.translation.height > 32 && abs(value.translation.height) > abs(value.translation.width) {
                clearSticky()
                model.setPanel(.none)
            }
        })
    }

    private var externalKeyboardPlaceholder: some View {
        VStack(spacing: 8) {
            Image(systemName: "keyboard").font(.system(size: 24)).foregroundColor(SessionStyle.color(0xFF6CA5FF))
            Text("正在使用外设").font(.system(size: 14, weight: .medium))
            Text(model.peripherals.keyboards.joined(separator: "、"))
                .font(.system(size: 12))
                .foregroundColor(SessionStyle.color(0xFFA0AAB8))
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, minHeight: 136)
        .background(SessionStyle.color(0xFF242932))
    }

    private var shortcutsBody: some View {
        VStack(spacing: 8) {
            if !editing {
                HStack {
                    Text("轻点发送快捷组合键").font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
                    Spacer()
                    Button("编辑") { editing = true }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SessionStyle.color(0xFF6CA5FF))
                        .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.top, 8)
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: tablet ? 4 : 3), spacing: 8) {
                        ForEach(Array(model.repository.preferences.shortcuts.enumerated()), id: \.offset) { _, shortcut in
                            Button {
                                if let keys = SessionShortcuts.keys(shortcut.combination) { sendShortcut(keys) }
                            } label: {
                                VStack(spacing: 3) {
                                    Text(shortcut.combination)
                                        .font(.system(size: 13, weight: .semibold))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                    if !shortcut.description.isEmpty {
                                        Text(shortcut.description)
                                            .font(.system(size: 10))
                                            .foregroundColor(SessionStyle.color(0xFF9AA5B4))
                                            .lineLimit(1)
                                    }
                                }
                                .padding(.horizontal, 6)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(SessionStyle.color(0xFF343B47))
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                }
                .frame(maxHeight: min(260, max(120, (size.height - model.keyboardHeight) * 0.45)))
            } else {
                shortcutEditor
            }
        }
        .background(SessionStyle.color(0xFF242932))
    }

    private var shortcutEditor: some View {
        let listMaxHeight = CGFloat(tablet ? 4 : 3) * 36
        return ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(Array(model.repository.preferences.shortcuts.enumerated()), id: \.offset) { index, shortcut in
                            HStack(spacing: 8) {
                                Text(shortcut.combination)
                                    .font(.system(size: 12, weight: .semibold))
                                    .lineLimit(1)
                                if !shortcut.description.isEmpty {
                                    Text(shortcut.description)
                                        .font(.system(size: 11))
                                        .foregroundColor(SessionStyle.color(0xFF9AA5B4))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 4)
                                Button("上移") { move(index, -1) }
                                    .font(.system(size: 11))
                                    .foregroundColor(index == 0 ? .gray : SessionStyle.color(0xFF6CA5FF))
                                    .disabled(index == 0)
                                    .buttonStyle(.plain)
                                Button("下移") { move(index, 1) }
                                    .font(.system(size: 11))
                                    .foregroundColor(index + 1 == model.repository.preferences.shortcuts.count ? .gray : SessionStyle.color(0xFF6CA5FF))
                                    .disabled(index + 1 == model.repository.preferences.shortcuts.count)
                                    .buttonStyle(.plain)
                                Button("删除") {
                                    model.run { try model.repository.updatePreferences { $0.shortcuts.remove(at: index) } }
                                }
                                .font(.system(size: 11))
                                .foregroundColor(SessionStyle.color(0xFFFF6B6B))
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 34)
                            .background(SessionStyle.color(0xFF343B47))
                            .cornerRadius(8)
                        }
                    }
                }
                .frame(maxHeight: listMaxHeight)

                HStack(spacing: 6) {
                    ForEach(["Ctrl", "Alt", "Shift", "Win"], id: \.self) { name in
                        let selected = selectedModifiers.contains(name)
                        Button {
                            if !selectedModifiers.insert(name).inserted { selectedModifiers.remove(name) }
                            compose()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: selected ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 12))
                                Text(name).font(.system(size: 12, weight: .medium))
                            }
                            .frame(maxWidth: .infinity, minHeight: 28)
                            .background(selected ? SessionStyle.blue.opacity(0.35) : SessionStyle.color(0xFF343B47))
                            .cornerRadius(7)
                        }
                        .buttonStyle(.plain)
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 5), spacing: 5) {
                    ForEach(Self.quickMainKeys, id: \.self) { name in
                        let selected = selectedMain == name
                        Button {
                            selectedMain = selected ? nil : name
                            compose()
                        } label: {
                            Text(name)
                                .font(.system(size: 11, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(maxWidth: .infinity, minHeight: 28)
                                .background(selected ? SessionStyle.blue : SessionStyle.color(0xFF343B47))
                                .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 6) {
                    TextField("Ctrl+Shift+S", text: $combination)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(size: 12))
                        .padding(.horizontal, 8)
                        .frame(height: 32)
                        .background(SessionStyle.color(0xFF1A1E26))
                        .cornerRadius(7)
                    TextField("备注", text: $description)
                        .font(.system(size: 12))
                        .padding(.horizontal, 8)
                        .frame(width: 88, height: 32)
                        .background(SessionStyle.color(0xFF1A1E26))
                        .cornerRadius(7)
                    Button("新增") {
                        model.run {
                            let next = try SessionShortcuts.add(model.repository.preferences.shortcuts, combination: combination, description: description)
                            try model.repository.updatePreferences { $0.shortcuts = next }
                            combination = ""
                            description = ""
                            selectedModifiers = []
                            selectedMain = nil
                        }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(SessionShortcuts.keys(combination) == nil ? Color.white.opacity(0.12) : SessionStyle.blue)
                    .cornerRadius(7)
                    .buttonStyle(.plain)
                    .disabled(SessionShortcuts.keys(combination) == nil)
                }

                HStack(spacing: 10) {
                    Button("恢复默认") {
                        model.run { try model.repository.updatePreferences { $0.shortcuts = SessionShortcuts.defaults } }
                    }
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(maxWidth: .infinity, minHeight: 32)
                    .background(SessionStyle.color(0xFF343B47))
                    .cornerRadius(8)
                    .buttonStyle(.plain)

                    Button("完成") { editing = false }
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background(SessionStyle.blue)
                        .cornerRadius(8)
                        .buttonStyle(.plain)
                }
            }
            .padding(10)
        }
        .frame(maxHeight: min(360, max(160, (size.height - model.keyboardHeight) * 0.56)))
    }

    private var pcKeyboardBody: some View {
        let selected = pages[min(page, pages.count - 1)]
        let maxBodyHeight = min(380, max(150, (size.height - model.keyboardHeight) * 0.54))
        let rowHeight = pcKeyboardRowHeight(availableHeight: maxBodyHeight, rows: selected.rows.count + 1, variant: variant)
        return VStack(spacing: 5) {
            HStack(spacing: 6) {
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    let released = combo.setEnabled(!combo.enabled)
                    releaseModifiers(released)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: combo.enabled ? "checkmark.square.fill" : "square")
                            .font(.system(size: 13))
                            .foregroundColor(combo.enabled ? SessionStyle.blue : .white.opacity(0.6))
                        Text("组合键模式")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(combo.enabled ? .white : .white.opacity(0.8))
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 28)
                    .background(combo.enabled ? SessionStyle.blue.opacity(0.22) : Color.white.opacity(0.06))
                    .cornerRadius(7)
                }
                .buttonStyle(.plain)

                if !combo.sticky.isEmpty {
                    Text(combinationStatus(combo.sticky))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(SessionStyle.color(0xFF6CA5FF))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Button("清除") { clearSticky() }
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 8)
                        .frame(height: 24)
                        .background(SessionStyle.blue.opacity(0.32))
                        .clipShape(Capsule())
                        .buttonStyle(.plain)
                } else {
                    Spacer(minLength: 4)
                    if combo.enabled {
                        Text("点按修饰键可保持按下")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
            .frame(height: 30)

            HStack(spacing: 4) {
                ForEach(PcKeyboard.modifiers(variant, macHost: model.isMacHost)) { key in
                    keyView(key, height: max(28, rowHeight - 2))
                }
            }

            ForEach(Array(selected.rows.enumerated()), id: \.offset) { _, keys in
                GeometryReader { row in
                    let totalWeight = keys.reduce(0.0) { $0 + $1.weight }
                    HStack(spacing: 3) {
                        ForEach(keys) { key in
                            keyView(key, height: rowHeight)
                                .frame(width: max(10, (row.size.width - CGFloat(keys.count - 1) * 3) * CGFloat(key.weight / max(totalWeight, 1))))
                        }
                    }
                }
                .frame(height: rowHeight)
            }

            HStack(spacing: 6) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, value in
                    Button(value.title) {
                        clearSticky()
                        page = index
                    }
                    .font(.system(size: 11, weight: page == index ? .semibold : .regular))
                    .foregroundColor(page == index ? .white : .white.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(page == index ? SessionStyle.blue.opacity(0.45) : Color.white.opacity(0.06))
                    .cornerRadius(7)
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(SessionStyle.color(0xFF1E222B))
        .simultaneousGesture(DragGesture(minimumDistance: 40).onEnded { value in
            if abs(value.translation.width) > abs(value.translation.height) {
                clearSticky()
                page = (page + 1) % pages.count
            }
        })
    }

    private func keyView(_ key: PcKey, height: CGFloat) -> some View {
        let isModifier = (0xe0...0xe7).contains(key.usage)
        let stickyActive = isModifier && combo.enabled && combo.contains(key.usage)
        return PcKeyCap(
            key: key,
            height: height,
            selected: stickyActive,
            down: {
                guard model.hasControl else { return }
                let usage = HidKeyMap.keyboard(key.usage)
                if isModifier && combo.enabled {
                    let active = combo.toggle(key.usage)
                    model.inputQueue.send { try await $0.key(owner: "pc-sticky", usage: usage, down: active) }
                } else {
                    model.inputQueue.send { try await $0.key(owner: "pc-key", usage: usage, down: true) }
                }
            },
            up: {
                if !(isModifier && combo.enabled) {
                    let usage = HidKeyMap.keyboard(key.usage)
                    model.inputQueue.send { try await $0.key(owner: "pc-key", usage: usage, down: false) }
                }
            }
        )
    }

    private func sendShortcut(_ keys: [Int]) {
        guard model.hasControl else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let usages = keys.map(HidKeyMap.keyboard)
        model.inputQueue.send { try await $0.shortcut(usages) }
    }

    private func clearSticky() {
        releaseModifiers(combo.clear())
    }

    private func releaseModifiers(_ usages: [Int]) {
        guard !usages.isEmpty else { return }
        let hid = usages.map(HidKeyMap.keyboard)
        model.inputQueue.send { input in
            for key in hid { try await input.key(owner: "pc-sticky", usage: key, down: false) }
        }
    }

    private func compose() { combination = composeShortcut(modifiers: selectedModifiers, mainKey: selectedMain) }
    private func move(_ index: Int, _ step: Int) { model.run { try model.repository.updatePreferences { $0.shortcuts = SessionShortcuts.move($0.shortcuts, from: index, by: step) } } }

    private func sendText(_ text: String) {
        guard model.hasControl, !text.isEmpty else { return }
        let native = model.session.peer.features.contains(FppFeature.INPUT_TEXT)
        let clipboard = model.session.clipboard
        let permitted = model.session.peer.permissions.contains(Caps.CLIPBOARD)
        model.inputQueue.send { input in
            if native { _ = try await input.text(text); return }
            if text.count <= 512, let strokes = legacyHidText(text) {
                for stroke in strokes {
                    try await input.shortcut((stroke.shift ? [HidKeyMap.keyboard(0xe1)] : []) + [HidKeyMap.keyboard(stroke.key)])
                }
                return
            }
            guard permitted, let offer = try await clipboard.offerForIme(text) else { throw AppFailure("旧宿主输入此文字需要剪贴板权限") }
            try await withTaskCancellationHandler(operation: { try await offer.fetched.value }, onCancel: { offer.fetched.cancel() })
            try Task.checkCancellation()
            try await input.shortcut([HidKeyMap.keyboard(0xe0), HidKeyMap.keyboard(0x19)])
        }
    }

    private func sendControl(_ kind: Fpp.TextControlKind) {
        guard model.hasControl else { return }
        let native = model.session.peer.features.contains(FppFeature.INPUT_TEXT)
        model.inputQueue.send { input in
            if native { _ = try await input.textControl(kind) }
            else { try await input.shortcut([HidKeyMap.keyboard(kind == .backspace ? 0x2a : kind == .forwardDelete ? 0x4c : 0x28)]) }
        }
    }
}

@MainActor private struct PcKeyCap: View {
    let key: PcKey
    let height: CGFloat
    let selected: Bool
    let down: () -> Void
    let up: () -> Void
    @State private var pressed = false

    var body: some View {
        Text(key.label)
            .font(.system(size: 11, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(selected || pressed ? SessionStyle.blue : SessionStyle.color(0xFF323946))
            .cornerRadius(6)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !pressed {
                            pressed = true
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            down()
                        }
                    }
                    .onEnded { _ in release() }
            )
            .onDisappear(perform: release)
            .accessibilityLabel(key.label)
    }

    private func release() {
        if pressed {
            pressed = false
            up()
        }
    }
}

@MainActor private struct RemoteImeInput: UIViewRepresentable {
    let active: Bool
    let text: (String) -> Void
    let control: (Fpp.TextControlKind) -> Void

    func makeUIView(context: Context) -> RemoteImeTextView {
        let view = RemoteImeTextView()
        view.backgroundColor = .clear
        view.textColor = .clear
        view.tintColor = .clear
        view.font = .systemFont(ofSize: 15)
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.onText = text
        view.onControl = control
        if active { DispatchQueue.main.async { view.becomeFirstResponder() } }
        return view
    }

    func updateUIView(_ view: RemoteImeTextView, context: Context) {
        view.onText = text
        view.onControl = control
        if active {
            if !view.isFirstResponder { DispatchQueue.main.async { if view.window != nil { view.becomeFirstResponder() } } }
        } else if view.isFirstResponder {
            DispatchQueue.main.async { view.resignFirstResponder() }
        }
    }

    static func dismantleUIView(_ view: RemoteImeTextView, coordinator: ()) {
        view.onText = { _ in }
        view.onControl = { _ in }
        view.resignFirstResponder()
    }
}

@MainActor private final class RemoteImeTextView: UITextView, UITextViewDelegate {
    var onText: (String) -> Void = { _ in }
    var onControl: (Fpp.TextControlKind) -> Void = { _ in }
    init() { super.init(frame: .zero, textContainer: nil); delegate = self }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func textViewDidChange(_ textView: UITextView) { commit() }
    override func unmarkText() { super.unmarkText(); commit() }
    override func deleteBackward() { if markedTextRange == nil && !hasText { onControl(.backspace) } else { super.deleteBackward() } }
    private func commit() {
        guard markedTextRange == nil, let value = text, !value.isEmpty else { return }
        text = ""
        if value == "\n" {
            onControl(.enter)
        } else if value.contains("\n") {
            let parts = value.components(separatedBy: "\n")
            for (index, part) in parts.enumerated() {
                if !part.isEmpty { onText(part) }
                if index < parts.count - 1 { onControl(.enter) }
            }
        } else {
            onText(value)
        }
    }
}
