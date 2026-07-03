import SwiftUI

struct GameResultOverlay: View {
    @Environment(AppCoordinator.self) private var coordinator
    let result: PendingGameResult

    var body: some View {
        ZStack {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        coordinator.pendingGameResult = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.trailing, 24)
                    .padding(.top, 20)
                }

                Spacer()

                if result.isWin {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.xuraGold)
                        .shadow(color: Color.xuraGold.opacity(0.6), radius: 20)
                        .padding(.bottom, 20)

                    Text("VICTORY")
                        .font(.montserrat(44, weight: .bold))
                        .foregroundStyle(LinearGradient.xuraSignature)
                } else {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.xuraPink)
                        .shadow(color: Color.xuraPink.opacity(0.5), radius: 20)
                        .padding(.bottom, 20)

                    Text("DEFEAT")
                        .font(.montserrat(44, weight: .bold))
                        .foregroundStyle(LinearGradient.xuraLost)
                }

                if !result.message.isEmpty {
                    Text(result.message)
                        .font(.xuraBody)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 12)
                }

                Spacer()

                XuraCardButton(
                    title: "BACK TO GAMES",
                    subtitle: "Choose a game",
                    systemIcon: "gamecontroller.fill",
                    color: .xuraGold
                ) {
                    coordinator.pendingGameResult = nil
                    coordinator.popToRoot()
                    coordinator.push(.selectGame)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }

            if result.isWin {
                ConfettiView()
            } else {
                DefeatParticlesView()
            }
        }
        .transition(.opacity)
    }
}
