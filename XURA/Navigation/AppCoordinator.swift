import SwiftUI
import Observation

@Observable
@MainActor
final class AppCoordinator {
    var root:      AppRoot = .splash
    var path       = NavigationPath()
    var wallet:    XRPWallet?
    var scannedQR: String? = nil   // set by ScanQRView, consumed by SendPaymentView

    let inactivityGuard = InactivityGuard()

    func startup() {
        guard UserPrefs.onboardingSeen else { root = .onboarding; return }
        guard KeychainHelper.passwordHash != nil else { root = .setPassword; return }
        guard KeychainHelper.seedExists else { root = .restoreOrCreate; return }
        root = .enterPassword
    }

    func unlockToMain() {
        // The seed is always saved with passwordHash as the "password" key
        if let hash = KeychainHelper.passwordHash {
            wallet = try? SeedStorage.load(password: hash)
        }
        root = .main
        inactivityGuard.unlock()
    }

    func lock() {
        wallet = nil
        path   = NavigationPath()
        root   = .enterPassword
    }

    func push(_ route: AppRoute) {
        path.append(route)
    }

    func pop() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func popToRoot() {
        path = NavigationPath()
    }
}
