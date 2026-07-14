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
                OnboardingView(startPage: coordinator.screenshotOnboardingPage) {
                    coordinator.screenshotOnboardingPage = 0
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
                .overlay {
                    ZStack {
                        if let result = coordinator.pendingGameResult {
                            if result.resultNumber != nil {
                                RouletteResultView()
                                    .environment(coordinator)
                                    .zIndex(1)
                            } else {
                                GameResultOverlay(result: result)
                                    .environment(coordinator)
                                    .zIndex(1)
                            }
                        }
                        if coordinator.pendingSlotResult != nil {
                            SlotResultView()
                                .environment(coordinator)
                                .zIndex(2)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.35), value: coordinator.pendingGameResult)
                    .animation(.easeInOut(duration: 0.35), value: coordinator.pendingSlotResult)
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: coordinator.root)
    }

    @ViewBuilder
    private func routeDestination(_ route: AppRoute) -> some View {
        switch route {
        case .setupReferral:
            SetupReferralView { coordinator.unlockToMain() }
        case .createWallet:
            CreateWalletView()
        case .verifyWallet:
            VerifyWalletView()
        case .restoreWallet:
            RestoreWalletView()
        case .sendPayment:
            SendPaymentView()
        case .receivePayment:
            ReceivePaymentView()
        case .transactionHistory:
            TransactionHistoryView()
        case .selectGame:
            SelectGameView()
        case .colorGame:
            ColorGameView()
        case .numberGame:
            NumberGameView()
        case .win(let message):
            WinView(message: message) { coordinator.pop() }
        case .lost(let message):
            LostView(message: message) { coordinator.pop() }
        case .rouletteGame:
            RouletteGameView()
        case .slotGame:
            SlotGameView()
        case .slotSpin(let bet):
            SlotSpinView(bet: bet)
        case .rulesColor:
            RulesColorView()
        case .rulesNumber:
            RulesNumberView()
        case .rulesRoulette:
            RulesRouletteView()
        case .rulesSlot:
            RulesSlotView()
        case .changePassword:
            ChangePasswordView()
        case .selectLanguage:
            SelectLanguageView()
        case .infoMain:
            InfoView()
        case .devSettings:
            DevSettingsView()
        case .referral:
            ReferralView()
        case .becomeReferral:
            BecomeReferralView()
        case .yourReferral:
            YourReferralView()
        case .infoReferral:
            InfoReferralView()
        case .scanQR:
            ScanQRView()
        }
    }
}
