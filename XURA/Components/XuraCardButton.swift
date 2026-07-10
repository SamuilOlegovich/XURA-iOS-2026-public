import SwiftUI

struct XuraCardButton: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let systemIcon: String
    let color: Color
    var glowDelay: Double = 0
    var iconSize: CGFloat = 22
    let action: () -> Void

    @State private var pulsing = false

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.xuraCardTitle)
                        .foregroundColor(color)
                    Text(subtitle)
                        .font(.xuraCardSub)
                        .foregroundColor(.xuraTextTertiary)
                }
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(color.opacity(pulsing ? 0.20 : 0.10))
                        .frame(width: 54, height: 54)
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(color.opacity(pulsing ? 0.50 : 0.22), lineWidth: 1)
                        .frame(width: 54, height: 54)
                    Image(systemName: systemIcon)
                        .font(.system(size: iconSize, weight: .medium))
                        .foregroundColor(color)
                        .scaleEffect(pulsing ? 1.10 : 0.96)
                }
                .shadow(color: color.opacity(pulsing ? 0.70 : 0.22), radius: pulsing ? 18 : 6, x: 0, y: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: 80)
            .xuraActionCard(border: color)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
        .onAppear {
            guard UserPrefs.animationsEnabled else {
                pulsing = true
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + glowDelay) {
                withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
        }
    }
}

#Preview {
    ZStack {
        Color.xuraBlack.ignoresSafeArea()
        VStack(spacing: 12) {
            XuraCardButton(title: "SEND", subtitle: "Send XRP payment",
                           systemIcon: "arrow.up.right.circle.fill", color: .xuraPink, glowDelay: 0) {}
            XuraCardButton(title: "REQUEST", subtitle: "Show QR code",
                           systemIcon: "qrcode.viewfinder", color: .xuraCyan, glowDelay: 0.63) {}
            XuraCardButton(title: "HISTORY", subtitle: "Transaction history",
                           systemIcon: "clock.arrow.circlepath", color: .xuraGold, glowDelay: 1.26) {}
        }
    }
}
