import SwiftUI

struct XuraCardButton: View {
    let title: String
    let subtitle: String
    let systemIcon: String
    let color: Color
    let action: () -> Void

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
                        .fill(color.opacity(0.12))
                        .frame(width: 54, height: 54)
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(color.opacity(0.28), lineWidth: 1)
                        .frame(width: 54, height: 54)
                    Image(systemName: systemIcon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(color)
                }
                .shadow(color: color.opacity(0.45), radius: 10, x: 0, y: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: 80)
            .xuraActionCard(border: color)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
    }
}

#Preview {
    ZStack {
        Color.xuraBlack.ignoresSafeArea()
        VStack(spacing: 12) {
            XuraCardButton(title: "SEND", subtitle: "Send XRP payment",
                           systemIcon: "arrow.up.right.circle.fill", color: .xuraPink) {}
            XuraCardButton(title: "REQUEST", subtitle: "Show QR code",
                           systemIcon: "qrcode.viewfinder", color: .xuraCyan) {}
            XuraCardButton(title: "HISTORY", subtitle: "Transaction history",
                           systemIcon: "clock.arrow.circlepath", color: .xuraGold) {}
        }
    }
}
