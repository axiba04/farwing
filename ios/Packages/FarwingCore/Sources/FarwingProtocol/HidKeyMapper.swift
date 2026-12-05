import Foundation

public extension HidKeyMap {
    static func functionKey(_ number: Int) -> UInt32? {
        if (1...12).contains(number) { return keyboard(0x39 + number) }
        if (13...24).contains(number) { return keyboard(0x68 + number - 13) }
        return nil
    }
    static func windowsScanCode(_ scan: Int) -> UInt32? { windowsScans[scan] }
    static func androidKeyCode(_ code: Int, scanCode: Int = 0) -> UInt32? {
        let special = [86:keyboard(0x64),122:keyboard(0x90),123:keyboard(0x91),144:consumer(0x194),166:consumer(0x226)]
        if let value = special[scanCode] { return value }
        if (183...194).contains(scanCode) { return keyboard(0x68 + scanCode - 183) }
        if (29...54).contains(code) { return keyboard(4 + code - 29) }
        if (8...16).contains(code) { return keyboard(0x1e + code - 8) }
        if code == 7 { return keyboard(0x27) }
        if (131...142).contains(code) { return keyboard(0x3a + code - 131) }
        if (145...153).contains(code) { return keyboard(0x59 + code - 145) }
        return androidSpecial[code]
    }
}
public struct KeySubstitutions: Equatable, Sendable {
    public var rightAltAsEscape: Bool, rightCtrlAsGui: Bool, altCapsAsAltTab: Bool
    public init(rightAltAsEscape: Bool = false, rightCtrlAsGui: Bool = false, altCapsAsAltTab: Bool = false) {
        self.rightAltAsEscape = rightAltAsEscape; self.rightCtrlAsGui = rightCtrlAsGui; self.altCapsAsAltTab = altCapsAsAltTab
    }
}
public struct HidKeyMapper: Sendable {
    public var substitutions: KeySubstitutions
    private var held: [Int: UInt32] = [:]
    private var order: [Int] = []
    public init(substitutions: KeySubstitutions = KeySubstitutions()) { self.substitutions = substitutions }
    /// iOS hardware input supplies the HID usage directly; physical identity stays stable through key-up.
    public mutating func event(physical: Int, usage: UInt32?, down: Bool, repeat repeated: Bool = false) -> Fpp.Key? {
        if !down {
            guard let released = held.removeValue(forKey: physical) else { return nil }
            order.removeAll { $0 == physical }
            return held.values.contains(released) ? nil : Fpp.Key(usage: released)
        }
        if let value = held[physical] { return Fpp.Key(usage: value, down: true, repeat: true) }
        guard let usage else { return nil }
        let mapped: UInt32
        if substitutions.rightAltAsEscape && usage == HidKeyMap.RIGHT_ALT { mapped = HidKeyMap.ESCAPE }
        else if substitutions.rightCtrlAsGui && usage == HidKeyMap.RIGHT_CTRL { mapped = HidKeyMap.RIGHT_GUI }
        else if substitutions.altCapsAsAltTab && usage == HidKeyMap.CAPS_LOCK && held.values.contains(where: { $0 == HidKeyMap.LEFT_ALT || $0 == HidKeyMap.RIGHT_ALT }) { mapped = HidKeyMap.TAB }
        else { mapped = usage }
        let alreadyHeld = held.values.contains(mapped)
        held[physical] = mapped; order.append(physical)
        return Fpp.Key(usage: mapped, down: true, repeat: repeated || alreadyHeld)
    }
    public mutating func releaseAll() -> [Fpp.Key] {
        var seen = Set<UInt32>()
        let values = order.compactMap { held[$0] }.filter { seen.insert($0).inserted }.reversed().map { Fpp.Key(usage: $0) }
        held.removeAll(); order.removeAll(); return values
    }
}
