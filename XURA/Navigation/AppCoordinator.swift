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
        // UserDefaults is wiped on reinstall; Keychain is not.
        // If this key is absent it means a fresh install — clear stale Keychain data.
        let installedKey = "xura_installed"
        if !UserDefaults.standard.bool(forKey: installedKey) {
            KeychainHelper.deleteAll()
            UserDefaults.standard.set(true, forKey: installedKey)
        }

        guard UserPrefs.onboardingSeen else { root = .onboarding; return }
        guard KeychainHelper.passwordHash != nil else { root = .setPassword; return }
        guard KeychainHelper.seedExists else { root = .restoreOrCreate; return }
        root = .enterPassword
    }

    func unlockToMain() {
        if let hash = KeychainHelper.passwordHash {
            wallet = try? SeedStorage.load(password: hash)
        }
        path = NavigationPath()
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
