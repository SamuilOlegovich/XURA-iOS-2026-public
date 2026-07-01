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
                Image(systemName: systemIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 28, height: 28)
                    .foregroundColor(color)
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
                           systemIcon: "paperplane.fill", color: .xuraPink) {}
            XuraCardButton(title: "REQUEST", subtitle: "Show QR code",
                           systemIcon: "qrcode", color: .xuraCyan) {}
            XuraCardButton(title: "HISTORY", subtitle: "Transaction history",
                           systemIcon: "clock.fill", color: .xuraGold) {}
        }
    }
}
