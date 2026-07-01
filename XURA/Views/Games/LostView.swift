import SwiftUI

struct LostView: View {
    let message: String
    var onBack: () -> Void

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                Image(systemName: "xmark.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundColor(.xuraPink)
                    .padding(.bottom, 24)

                gradientText("DEFEAT", gradient: .xuraLost, size: 36)

                if !message.isEmpty {
                    Text(message)
                        .font(.xuraBody)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 20)
                }

                Spacer()

                XuraCardButton(
                    title: "BACK TO GAMES",
                    subtitle: "Try again",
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
    LostView(message: "-1.0 XRP", onBack: {})
}
