import SwiftUI

struct RootView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        Group {
            switch coordinator.root {
            case .splash:
                SplashView {
                    coordinator.startup()
                }
            case .onboarding:
                OnboardingView {
                    UserPrefs.onboardingSeen = true
                    coordinator.startup()
                }
            case .setPassword:
                NavigationStack {
                    SetPasswordView {
                        coordinator.startup()
                    }
                }
            case .restoreOrCreate:
                NavigationStack(path: Bindable(coordinator).path) {
                    RestoreOrCreateView()
                        .navigationDestination(for: AppRoute.self) { route in
                            routeDestination(route)
                        }
                }
                .environment(coordinator)
            case .enterPassword:
                EnterPasswordView {
                    coordinator.unlockToMain()
                }
            case .main:
                NavigationStack(path: Bindable(coordinator).path) {
                    MainTabView()
                        .navigationDestination(for: AppRoute.self) { route in
                            routeDestination(route)
                        }
                }
                .environment(coordinator)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: coordinator.root)
    }

    @ViewBuilder
    private func routeDestination(_ route: AppRoute) -> some View {
        switch route {
        case .createWallet:
            CreateWalletView()
        case .verifyWallet:
            VerifyWalletView()
        case .restoreWallet:
            RestoreWalletView()
        case .sendPayment:
            Text("SendPaymentView — coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        case .receivePayment:
            Text("ReceivePaymentView — coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        case .transactionHistory:
            Text("TransactionHistoryView — coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        case .selectGame:
            SelectGameView()
        case .colorGame:
            Text("ColorGameView — coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        case .numberGame:
            Text("NumberGameView — coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        case .win(let message):
            WinView(message: message) { coordinator.popToRoot() }
        case .lost(let message):
            LostView(message: message) { coordinator.popToRoot() }
        default:
            Text("Coming soon")
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.xuraBlack)
        }
    }
}
