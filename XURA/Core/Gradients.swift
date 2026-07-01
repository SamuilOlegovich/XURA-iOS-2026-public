import SwiftUI

extension LinearGradient {
    static let xuraSignature = LinearGradient(
        colors: [.xuraCyan, .xuraBlue, .xuraIndigo, .xuraPurple,
                 .xuraMagenta, .xuraPink, .xuraOrange, .xuraGold],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let xuraLost = LinearGradient(
        colors: [Color(hex: "#9020D0"), Color(hex: "#D02090"), Color(hex: "#FF2040")],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let xuraWin = LinearGradient(
        colors: [Color(hex: "#FFE040"), Color(hex: "#FFB000"),
                 Color(hex: "#FF6A00"), Color(hex: "#FFB000"), Color(hex: "#FFE040")],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let xuraBackground = LinearGradient(
        colors: [.xuraBlack, .xuraSurface],
        startPoint: .top,
        endPoint: .bottom
    )
}
