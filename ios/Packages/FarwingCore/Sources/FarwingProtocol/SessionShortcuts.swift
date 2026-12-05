import Foundation

public struct SessionShortcut: Codable, Equatable, Sendable {
    public var combination: String
    public var description: String
    public init(_ combination: String, _ description: String = "") { self.combination = combination; self.description = description }
    private enum CodingKeys: String, CodingKey { case combination, description }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        combination = try c.decode(String.self, forKey: .combination)
        description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
    }
}
public enum SessionShortcuts {
    public static let maxCount = 40
    public static let defaults: [SessionShortcut] = [
        .init("Ctrl+C", "复制"), .init("Ctrl+V", "粘贴"), .init("Alt+Tab", "切换应用"), .init("Ctrl+A", "全选"),
        .init("Ctrl+Z", "撤销"), .init("Ctrl+X", "剪切"), .init("Ctrl+S", "保存"), .init("Win+D", "桌面"),
        .init("Win+Tab", "所有窗口"), .init("Alt+F4", "关闭窗口"), .init("Win+L", "锁屏"), .init("Alt+A"),
        .init("Win", "开始菜单"), .init("Tab")
    ]
    private static let names: [String: Int] = {
        var map = ["CTRL":0xe0,"SHIFT":0xe1,"ALT":0xe2,"WIN":0xe3,"ENTER":0x28,"ESC":0x29,"BACKSPACE":0x2a,
            "TAB":0x2b,"SPACE":0x2c,"CAPS":0x39,"PRTSCR":0x46,"SCRLK":0x47,"PAUSE":0x48,"INS":0x49,
            "HOME":0x4a,"PGUP":0x4b,"DEL":0x4c,"END":0x4d,"PGDN":0x4e,"RIGHT":0x4f,"LEFT":0x50,"DOWN":0x51,"UP":0x52]
        for (i,c) in "ABCDEFGHIJKLMNOPQRSTUVWXYZ".enumerated() { map[String(c)] = 4 + i }
        for (i,c) in "1234567890".enumerated() { map[String(c)] = 0x1e + i }
        for i in 1...12 { map["F\(i)"] = 0x39 + i }
        return map
    }()
    public static func keys(_ combination: String) -> [Int]? {
        let parts = combination.components(separatedBy: "+").map { $0.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() }
        guard (1...6).contains(parts.count), Set(parts).count == parts.count else { return nil }
        let values = parts.compactMap { names[$0] }; return values.count == parts.count ? values : nil
    }
    public static func add(_ items: [SessionShortcut], combination: String, description: String) throws -> [SessionShortcut] {
        guard items.count < maxCount else { throw WireError.limit("最多保存 40 个快捷键") }
        let canonical = combination.components(separatedBy: "+").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.joined(separator: "+")
        guard keys(canonical) != nil else { throw WireError.malformed("请输入有效组合键，例如 Ctrl+Shift+S") }
        return items + [SessionShortcut(canonical, String(description.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32)))]
    }
    public static func move(_ items: [SessionShortcut], from: Int, by: Int) -> [SessionShortcut] {
        guard [-1,1].contains(by), items.indices.contains(from), items.indices.contains(from+by) else { return items }
        var copy = items; copy.insert(copy.remove(at: from), at: from+by); return copy
    }
}

public func chunkUtf8ByCodePoints(_ text: String, maxBytes: Int = 2048) throws -> [String] {
    guard maxBytes > 0 else { throw WireError.limit("UTF-8 chunk size") }
    let scalars = Array(text.unicodeScalars)
    var chunks: [String] = [], current = "", bytes = 0, i = 0
    while i < scalars.count {
        var next = String(scalars[i]); i += 1
        if maxBytes >= 2, next == "\r", i < scalars.count, scalars[i].value == 10 { next += "\n"; i += 1 }
        let size = next.utf8.count
        guard size <= maxBytes else { throw WireError.limit("Code point exceeds UTF-8 chunk limit") }
        if bytes + size > maxBytes { chunks.append(current); current = ""; bytes = 0 }
        current += next; bytes += size
    }
    if !current.isEmpty { chunks.append(current) }
    return chunks
}
