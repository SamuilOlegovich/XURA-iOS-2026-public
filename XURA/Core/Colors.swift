import SwiftUI

extension Color {
    // Backgrounds
    static let xuraBlack   = Color(hex: "#000000")
    static let xuraSurface = Color(hex: "#08081A")
    static let xuraCard    = Color(hex: "#0D0D20")

    // Signature palette
    static let xuraCyan    = Color(hex: "#00D4FF")
    static let xuraBlue    = Color(hex: "#4080FF")
    static let xuraIndigo  = Color(hex: "#6040FF")
    static let xuraPurple  = Color(hex: "#9020D0")
    static let xuraMagenta = Color(hex: "#D020A0")
    static let xuraPink    = Color(hex: "#FF2080")
    static let xuraOrange  = Color(hex: "#FF5020")
    static let xuraGold    = Color(hex: "#FFB000")

    // Text hierarchy
    static let xuraTextPrimary   = Color.white
    static let xuraTextSecondary = Color.white.opacity(0.80)
    static let xuraTextTertiary  = Color.white.opacity(0.50)
    static let xuraTextMuted     = Color.white.opacity(0.50)

    // States
    static let xuraSuccess = Color(hex: "#00FF88")
    static let xuraError   = Color(hex: "#FF3060")
    static let xuraWarning = Color(hex: "#FFB000")

    // Glass
    static let xuraGlassFill         = Color.white.opacity(0.10)
    static let xuraGlassBorder       = Color.white.opacity(0.20)
    static let xuraGlassBorderStrong = Color.white.opacity(0.30)

    init(hex: String) {
        let hex = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int & 0xFF)         / 255
        self.init(red: r, green: g, blue: b)
    }
}
