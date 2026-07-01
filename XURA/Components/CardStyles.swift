import SwiftUI

struct XuraActionCard: ViewModifier {
    let borderColor: Color
    func body(content: Content) -> some View {
        content
            .background(Color.xuraCard)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(borderColor, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

struct XuraGlassCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.xuraGlassFill)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.xuraGlassBorder, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

extension View {
    func xuraActionCard(border: Color) -> some View {
        modifier(XuraActionCard(borderColor: border))
    }
    func xuraGlassCard() -> some View {
        modifier(XuraGlassCard())
    }
}
