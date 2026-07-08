import SwiftUI
import Observation

struct PendingGameResult: Equatable {
    let isWin:   Bool
    let message: String
}

struct PendingSlotResult: Equatable {
    let stops:  [Int]    // [p0, p1, p2] stop positions
    let isWin:  Bool
    let payout: Double
}

@Observable
@MainActor
final class AppCoordinator {
    var root:               AppRoot = .splash
    var path                = NavigationPath()
    var wallet:             XRPWallet?
    var scannedQR:          String? = nil
    var pendingGameResult:  PendingGameResult?  = nil
    var pendingSlotResult:  PendingSlotResult?  = nil
    var selectedTab:        Int = 0

    private var liveWaitTask: Task<Void, Never>? = nil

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

    func startLiveBackgroundWait() {
        liveWaitTask?.cancel()
        liveWaitTask = Task { @MainActor in
            // Brief pause so any in-progress WebSocket wait cancellation propagates through
            // the XrplWebSocket actor before we register a new continuation.
            try? await Task.sleep(for: .milliseconds(200))
            do {
                let event = try await XrplWebSocket.shared.waitForPayment(
                    timeout: TimeInterval(UserPrefs.betTimeout)
                )
                // Route to SlotResultView for SLOT responses; generic overlay for others
                if let slotResult = parseSlotResult(event) {
                    pendingSlotResult = slotResult
                } else {
                    pendingGameResult = parseLiveResult(event)
                }
            } catch {
                // timeout or cancelled — ignore
            }
        }
    }

    private func parseSlotResult(_ event: [String: Any]) -> PendingSlotResult? {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased(),
              text.hasPrefix("SLOT:")
        else { return nil }

        let parts = text.components(separatedBy: ":")
        guard parts.count >= 3 else { return nil }
        let stopParts = parts[1].components(separatedBy: ",")
        guard stopParts.count >= 3,
              let p0 = Int(stopParts[0].trimmingCharacters(in: .whitespaces)),
              let p1 = Int(stopParts[1].trimmingCharacters(in: .whitespaces)),
              let p2 = Int(stopParts[2].trimmingCharacters(in: .whitespaces))
        else { return nil }

        let isWin  = parts[2].trimmingCharacters(in: .whitespaces) == "WIN"
        let meta   = event["meta"] as? [String: Any]
        let drops  = (meta?["delivered_amount"] as? String).flatMap(UInt64.init) ?? 0
        return PendingSlotResult(stops: [p0, p1, p2], isWin: isWin, payout: Double(drops) / 1_000_000)
    }

    private func parseLiveResult(_ event: [String: Any]) -> PendingGameResult? {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased()
        else { return nil }

        let meta   = event["meta"] as? [String: Any]
        let drops  = (meta?["delivered_amount"] as? String).flatMap(UInt64.init) ?? 0
        let xrpStr = String(format: "+%.6f XRP", Double(drops) / 1_000_000)

        let parts = text.components(separatedBy: ":")
        var win   = false

        if text.hasPrefix("SLOT:"), parts.count >= 3 {
            // Server: SLOT:{p0},{p1},{p2}:{WIN|LOSE}
            win = parts[2] == "WIN"
        } else if text.hasPrefix("RLT:") {
            if parts.count >= 3 {
                win = parts[1] == "LOTTO" || parts[2] == "WIN"
            }
        } else {
            let cmd = parts[0]
            win = cmd == "WIN" || cmd == "JKPT" || cmd == "LOTO"
        }

        return PendingGameResult(isWin: win, message: win ? xrpStr : "")
    }
}
