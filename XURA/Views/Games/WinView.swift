import SwiftUI

struct WinView: View {
    let message: String
    var onBack: () -> Void

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
                    .padding(.top, 32)
                    .padding(.horizontal, 80)

                gradientText("VICTORY", gradient: .xuraSignature, size: 44)
                    .padding(.top, 12)

                if !message.isEmpty {
                    Text(message)
                        .font(.xuraBody)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 12)
                }

                Spacer()

                XuraCardButton(
                    title: "BACK TO GAMES",
                    subtitle: "Play again",
                    systemIcon: "gamecontroller.fill",
                    color: .xuraGold,
                    action: onBack
                )
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private func gradientText(_ text: String, gradient: LinearGradient, size: CGFloat) -> some View {
        Text(text)
            .font(.montserrat(size, weight: .bold))
            .overlay(gradient.mask(Text(text).font(.montserrat(size, weight: .bold))))
    }
}

#Preview {
    WinView(message: "+3.5 XRP", onBack: {})
}
