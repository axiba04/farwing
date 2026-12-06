import Foundation

struct PcKey: Equatable, Identifiable {
    let label: String
    let usage: Int
    var weight: Double = 1
    var id: Int { usage }
    init(_ label: String, _ usage: Int, _ weight: Double = 1) { self.label = label; self.usage = usage; self.weight = weight }
}
enum PcKeyboardVariant { case compact, landscape, tablet }
struct PcKeyboardPage { let title: String; let rows: [[PcKey]] }
func pcKeyboardVariant(width: CGFloat, height: CGFloat, tablet: Bool) -> PcKeyboardVariant { if tablet && width >= 720 { return .tablet }; return width > height && width >= 560 ? .landscape : .compact }
struct CombinationKeyState: Equatable {
    private(set) var enabled = false
    private(set) var sticky: [Int] = []
    mutating func setEnabled(_ value: Bool) -> [Int] {
        enabled = value
        return clear()
    }
    mutating func toggle(_ usage: Int) -> Bool {
        guard enabled else { return false }
        if let index = sticky.firstIndex(of: usage) {
            sticky.remove(at: index)
            return false
        }
        sticky.append(usage)
        return true
    }
    func contains(_ usage: Int) -> Bool { sticky.contains(usage) }
    mutating func clear() -> [Int] {
        let released = Array(sticky.reversed())
        sticky.removeAll()
        return released
    }
}

func pcKeyboardRowHeight(availableHeight: CGFloat, rows: Int, variant: PcKeyboardVariant) -> CGFloat {
    guard availableHeight > 0, rows > 0 else { return 34 }
    let usable = availableHeight - 38 - 32 - 30 - 16
    let raw = usable / CGFloat(rows)
    switch variant {
    case .compact: return min(max(raw, 30), 36)
    case .landscape: return min(max(raw, 26), 34)
    case .tablet: return min(max(raw, 32), 42)
    }
}

enum PcKeyboard {
    static let modifiers = [PcKey("Ctrl",0xe0), PcKey("Shift",0xe1), PcKey("Alt",0xe2), PcKey("Win",0xe3)]
    private static func letters(_ text: String) -> [PcKey] { text.unicodeScalars.map { PcKey(String($0), Int($0.value) - 65 + 4) } }
    private static var digits: [PcKey] { Array("1234567890").enumerated().map { PcKey(String($0.element), 0x1e + $0.offset) } }
    private static var functions: [PcKey] { (1...12).map { PcKey("F\($0)",0x39 + $0) } }
    private static let symbols = [PcKey("-_",0x2d), PcKey("=+",0x2e), PcKey("[{",0x2f), PcKey("]}",0x30), PcKey("\\|",0x31), PcKey(";:",0x33), PcKey("'\"",0x34), PcKey(",<",0x36), PcKey(".>",0x37), PcKey("/?",0x38)]
    private static func localize(_ key: PcKey, macHost: Bool) -> PcKey {
        guard macHost else { return key }
        switch key.label {
        case "Win": return PcKey("Cmd", key.usage, key.weight)
        case "Alt": return PcKey("Opt", key.usage, key.weight)
        case "LAlt": return PcKey("LOpt", key.usage, key.weight)
        case "RAlt": return PcKey("ROpt", key.usage, key.weight)
        default: return key
        }
    }
    static func modifiers(_ variant: PcKeyboardVariant, macHost: Bool = false) -> [PcKey] {
        let base = variant == .tablet ? modifiers + [PcKey("RAlt",0xe6),PcKey("RCtrl",0xe4)] : modifiers
        return base.map { localize($0, macHost: macHost) }
    }
    static func pages(_ variant: PcKeyboardVariant, macHost: Bool = false) -> [PcKeyboardPage] {
        let raw: [PcKeyboardPage]
        if variant == .compact {
            raw = [
                .init(title: "主键盘", rows: [digits, letters("QWERTYUIOP"), letters("ASDFGHJKL") + [PcKey("⌫",0x2a)], letters("ZXCVBNM") + [PcKey("空格",0x2c,2),PcKey("回车",0x28,1.5)]]),
                .init(title: "功能·符号·方向", rows: [symbols, functions, [PcKey("PrtScr",0x46),PcKey("ScrLK",0x47),PcKey("Pause",0x48),PcKey("Esc",0x29),PcKey("Tab",0x2b),PcKey("`~",0x35)], [PcKey("Ins",0x49),PcKey("Home",0x4a),PcKey("PgUp",0x4b),PcKey("Caps",0x39),PcKey("↑",0x52)], [PcKey("Del",0x4c),PcKey("End",0x4d),PcKey("PgDn",0x4e),PcKey("←",0x50),PcKey("↓",0x51),PcKey("→",0x4f)]])
            ]
        } else {
            let tablet = variant == .tablet
            var main: [[PcKey]] = [
                [PcKey("`~",0x35)] + digits + Array(symbols.prefix(2)) + [PcKey("⌫",0x2a,1.6)],
                [PcKey("Tab",0x2b,1.4)] + letters("QWERTYUIOP") + Array(symbols[2...4]),
                [PcKey("Caps",0x39,1.6)] + letters("ASDFGHJKL") + Array(symbols[5...6]) + [PcKey("回车",0x28,1.8)],
                [tablet ? PcKey("LShift",0xe1,1.8) : PcKey("Esc",0x29)] + letters("ZXCVBNM") + Array(symbols[7...9]) + (tablet ? [PcKey("RShift",0xe5),PcKey("↑",0x52)] : [PcKey("↑",0x52),PcKey("Del",0x4c)]),
                (tablet ? [PcKey("LCtrl",0xe0),PcKey("Win",0xe3),PcKey("LAlt",0xe2)] : []) + [PcKey("Home",0x4a),PcKey("End",0x4d),PcKey("空格",0x2c,4)] + (tablet ? [PcKey("RAlt",0xe6),PcKey("RCtrl",0xe4),PcKey("Menu",0x65)] : []) + [PcKey("PgUp",0x4b),PcKey("PgDn",0x4e),PcKey("←",0x50),PcKey("↓",0x51),PcKey("→",0x4f)]
            ]
            if tablet { main.insert([PcKey("Esc",0x29)] + functions + [PcKey("Del",0x4c)], at: 0) }
            let numeric: [[PcKey]] = tablet ? [
                [PcKey("NumLk",0x53),PcKey("KP/",0x54),PcKey("KP*",0x55),PcKey("KP-",0x56),PcKey("PrtScr",0x46),PcKey("ScrLK",0x47),PcKey("Pause",0x48)],
                [PcKey("7",0x5f),PcKey("8",0x60),PcKey("9",0x61),PcKey("KP+",0x57),PcKey("Ins",0x49),PcKey("Home",0x4a),PcKey("PgUp",0x4b)],
                [PcKey("4",0x5c),PcKey("5",0x5d),PcKey("6",0x5e),PcKey("KP=",0x67),PcKey("Del",0x4c),PcKey("End",0x4d),PcKey("PgDn",0x4e)],
                [PcKey("1",0x59),PcKey("2",0x5a),PcKey("3",0x5b),PcKey("Num↵",0x58),PcKey("Esc",0x29),PcKey("↑",0x52),PcKey("Menu",0x65)],
                [PcKey("0",0x62,2),PcKey(".",0x63),PcKey("Tab",0x2b),PcKey("←",0x50),PcKey("↓",0x51),PcKey("→",0x4f)]
            ] : [
                [PcKey("Esc",0x29)] + functions,
                [PcKey("PrtScr",0x46),PcKey("ScrLK",0x47),PcKey("Pause",0x48),PcKey("Ins",0x49),PcKey("Del",0x4c),PcKey("NumLk",0x53),PcKey("KP/",0x54),PcKey("KP*",0x55),PcKey("KP-",0x56)],
                [PcKey("Home",0x4a),PcKey("↑",0x52),PcKey("PgUp",0x4b),PcKey("KP7",0x5f),PcKey("KP8",0x60),PcKey("KP9",0x61),PcKey("KP+",0x57)],
                [PcKey("←",0x50),PcKey("↓",0x51),PcKey("→",0x4f),PcKey("KP4",0x5c),PcKey("KP5",0x5d),PcKey("KP6",0x5e),PcKey("Num↵",0x58)],
                [PcKey("End",0x4d),PcKey("PgDn",0x4e),PcKey("Menu",0x65),PcKey("KP1",0x59),PcKey("KP2",0x5a),PcKey("KP3",0x5b),PcKey("KP0",0x62),PcKey("KP.",0x63)]
            ]
            raw = [.init(title: tablet ? "全键盘" : "主键盘", rows: main), .init(title: tablet ? "数字小键盘·导航" : "功能·小键盘", rows: numeric)]
        }
        guard macHost else { return raw }
        return raw.map { page in PcKeyboardPage(title: page.title, rows: page.rows.map { $0.map { localize($0, macHost: true) } }) }
    }
}

struct LegacyHidStroke: Equatable { let key: Int; let shift: Bool }
func legacyHidText(_ text: String) -> [LegacyHidStroke]? {
    let normal = Array("-=[]\\;'`,./"), shifted = Array("_+{}|:\"~<>?"), punctuation = [0x2d,0x2e,0x2f,0x30,0x31,0x33,0x34,0x35,0x36,0x37,0x38], numbers = Array("!@#$%^&*()")
    var result: [LegacyHidStroke] = []
    for character in text.replacingOccurrences(of: "\r\n", with: "\n") {
        let scalar = character.asciiValue
        let value: LegacyHidStroke
        if let scalar, (97...122).contains(scalar) { value = .init(key: Int(scalar)-97+4, shift: false) }
        else if let scalar, (65...90).contains(scalar) { value = .init(key: Int(scalar)-65+4, shift: true) }
        else if let scalar, (49...57).contains(scalar) { value = .init(key: Int(scalar)-49+0x1e, shift: false) }
        else if character == "0" { value = .init(key: 0x27, shift: false) }
        else if character == " " { value = .init(key: 0x2c, shift: false) }
        else if character == "\n" || character == "\r" { value = .init(key: 0x28, shift: false) }
        else if character == "\t" { value = .init(key: 0x2b, shift: false) }
        else if let index = normal.firstIndex(of: character) { value = .init(key: punctuation[index], shift: false) }
        else if let index = shifted.firstIndex(of: character) { value = .init(key: punctuation[index], shift: true) }
        else if let index = numbers.firstIndex(of: character) { value = .init(key: 0x1e+index, shift: true) }
        else { return nil }; result.append(value)
    }; return result
}
