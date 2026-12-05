import SwiftUI

enum FarwingTheme {
    static let primary = Color(hex: 0x3A7BFC), error = Color(hex: 0xE63E24)
    static let background = adaptive(0xF0F4F7, 0x111114), card = adaptive(0xFFFFFF, 0x1C1C20)
    static let field = adaptive(0xF4F6F9, 0x27272D), text = adaptive(0x1D232C, 0xF1F1F4), secondary = adaptive(0x87909C, 0x9B9BA5)
    static let line = adaptive(0xEEF0F3, 0x303037)
    private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { traits in UIColor(red: CGFloat(((traits.userInterfaceStyle == .dark ? dark : light) >> 16) & 255) / 255,
            green: CGFloat(((traits.userInterfaceStyle == .dark ? dark : light) >> 8) & 255) / 255,
            blue: CGFloat((traits.userInterfaceStyle == .dark ? dark : light) & 255) / 255, alpha: 1) })
    }
}
extension Color { init(hex: UInt32) { self.init(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255) } }
