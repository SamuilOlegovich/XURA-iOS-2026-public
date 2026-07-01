import SwiftUI
import Observation

@Observable
@MainActor
final class AppCoordinator {
    var root: AppRoot = .splash
    var path = NavigationPath()

    let inactivityGuard = InactivityGuard()

    func startup() {
        guard UserPrefs.onboardingSeen else { root = .onboarding; return }
        guard KeychainHelper.passwordHash != nil else { root = .setPassword; return }
        guard KeychainHelper.seedExists else { root = .restoreOrCreate; return }
        root = .enterPassword
    }

    func unlockToMain() {
        root = .main
        inactivityGuard.unlock()
    }

    func lock() {
        path = NavigationPath()
        root = .enterPassword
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
