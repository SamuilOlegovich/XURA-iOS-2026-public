import SwiftUI

struct RestoreOrCreateView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                XuraLogo()
                    .padding(.bottom, 48)

                Text("YOUR WALLET")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                Text("Create a new XRP wallet or restore\nan existing one with your seed phrase")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 48)

                Spacer()

                VStack(spacing: 12) {
                    XuraCardButton(
                        title: "CREATE NEW WALLET",
                        subtitle: "Generate a new XRP address",
                        systemIcon: "plus.circle.fill",
                        color: .xuraCyan
                    ) {
                        coordinator.push(.createWallet)
                    }

                    XuraCardButton(
                        title: "RESTORE WALLET",
                        subtitle: "Enter your seed phrase",
                        systemIcon: "arrow.counterclockwise.circle.fill",
                        color: .xuraGold
                    ) {
                        coordinator.push(.restoreWallet)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

#Preview {
    RestoreOrCreateView()
        .environment(AppCoordinator())
}
