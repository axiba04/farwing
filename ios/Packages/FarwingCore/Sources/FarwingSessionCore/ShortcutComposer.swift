import Foundation

public func combinationStatus<S: Sequence>(_ keys: S) -> String where S.Element == Int {
    let keys = Set(keys), names = ["Ctrl", "Shift", "Alt", "Win", "RCtrl", "RShift", "RAlt", "RWin"]
    let active = names.enumerated().filter { keys.contains(0xe0 + $0.offset) }.map(\.element)
    return active.isEmpty ? "" : "已按住：" + active.joined(separator: " + ")
}
public func composeShortcut(modifiers: Set<String>, mainKey: String?) -> String {
    var parts = ["Ctrl", "Alt", "Shift", "Win"].filter { modifiers.contains($0) }
    if let key = mainKey, !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { parts.append(key == "PrintScreen" ? "PrtScr" : key) }
    return parts.joined(separator: "+")
}
