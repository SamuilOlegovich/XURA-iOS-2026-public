import SwiftUI
import Observation

struct PendingGameResult: Equatable {
    let isWin:        Bool
    let message:      String
    let resultNumber: Int?   // roulette result; nil for non-roulette or jackpot
}

struct PendingSlotResult: Equatable {
    let stops:  [Int]    // [p0, p1, p2] stop positions
    let isWin:  Bool
    let payout: Double
    let wins:   [(payline: SlotPayline, symbol: Int)]

    // Equatable ignores wins (tuples can't conform to protocols in Swift)
    static func == (lhs: PendingSlotResult, rhs: PendingSlotResult) -> Bool {
        lhs.stops == rhs.stops && lhs.isWin == rhs.isWin && lhs.payout == rhs.payout
    }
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
    var screenshotOnboardingPage: Int = 0
    #if DEBUG
    var debugMockTxRecords:     [XrplTxRecord]? = nil
    var debugAutoSelectTxMemo:  String?          = nil
    var debugShowRouletteWheel: Bool             = false
    #endif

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

        #if DEBUG
        // File-based signal bypasses cfprefsd caching that breaks direct plist writes.
        var _screenshotTarget: String? = nil
        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let f = docs.appendingPathComponent("xura_shot_target")
            _screenshotTarget = (try? String(contentsOf: f, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if _screenshotTarget == nil || _screenshotTarget!.isEmpty {
            _screenshotTarget = UserDefaults.standard.string(forKey: "xura_screenshots_target")
        }
        if let target = _screenshotTarget, !target.isEmpty {
            // Onboarding pages: handled before the onboardingSeen guard
            if target.hasPrefix("onboarding_") {
                let pageStr = target.dropFirst("onboarding_".count)
                screenshotOnboardingPage = Int(pageStr) ?? 0
                root = .onboarding
                return
            }
            wallet = XRPWallet.generate()
            switch target {
            case "restoreOrCreate":
                root = .restoreOrCreate
            case "createWallet":
                root = .restoreOrCreate
                path.append(AppRoute.createWallet)
            case "restoreWallet":
                root = .restoreOrCreate
                path.append(AppRoute.restoreWallet)
            case "enterPassword":
                root = .enterPassword
            case "main":
                root = .main; inactivityGuard.unlock()
            case "send":
                root = .main; inactivityGuard.unlock()
                path.append(AppRoute.sendPayment)
            case "receive":
                root = .main; inactivityGuard.unlock()
                path.append(AppRoute.receivePayment)
            case "history":
                root = .main; inactivityGuard.unlock()
                path.append(AppRoute.transactionHistory)
            case "selectGame":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
            case "slotGame":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.slotGame)
            case "colorGame":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.colorGame)
            case "numberGame":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.numberGame)
            case "rouletteGame":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.rouletteGame)
            case "rouletteWheel":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                debugShowRouletteWheel = true
                path.append(AppRoute.rouletteGame)
            case "settings":
                root = .main; selectedTab = 2; inactivityGuard.unlock()
            case "selectLanguage":
                root = .main; selectedTab = 2; inactivityGuard.unlock()
                path.append(AppRoute.selectLanguage)
            case "referral":
                root = .main; selectedTab = 2; inactivityGuard.unlock()
                path.append(AppRoute.referral)
            case "becomeReferral":
                root = .main; selectedTab = 2; inactivityGuard.unlock()
                path.append(AppRoute.becomeReferral)
            case "win":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.win(message: "+5.00 XRP"))
            case "lost":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.lost(message: ""))
            case "rulesSlot":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.rulesSlot)
            case "rulesRoulette":
                root = .main; selectedTab = 1; inactivityGuard.unlock()
                path.append(AppRoute.rulesRoulette)
            case "historyMock":
                root = .main; inactivityGuard.unlock()
                debugMockTxRecords = AppCoordinator.mockTxRecords()
                debugAutoSelectTxMemo = nil
                path.append(AppRoute.transactionHistory)
            case "slotDetail":
                root = .main; inactivityGuard.unlock()
                debugMockTxRecords = AppCoordinator.mockTxRecords()
                debugAutoSelectTxMemo = "SLOT:0,56,28:WIN"
                path.append(AppRoute.transactionHistory)
            case "rouletteDetail":
                root = .main; inactivityGuard.unlock()
                debugMockTxRecords = AppCoordinator.mockTxRecords()
                debugAutoSelectTxMemo = "RLT:R@1.0,N17@0.5:0"
                path.append(AppRoute.transactionHistory)
            case "rouletteWinDetail":
                root = .main; inactivityGuard.unlock()
                debugMockTxRecords = AppCoordinator.mockTxRecords()
                debugAutoSelectTxMemo = "RLT:17:WIN"
                path.append(AppRoute.transactionHistory)
            default:
                root = .restoreOrCreate
            }
            return
        }
        #endif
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
        let matrix = SlotReelStrip.buildMatrix(p0: p0, p1: p1, p2: p2)
        let wins   = isWin ? SlotReelStrip.evaluate(matrix: matrix) : []
        let meta   = event["meta"] as? [String: Any]
        let drops  = (meta?["delivered_amount"] as? String).flatMap(UInt64.init) ?? 0
        return PendingSlotResult(stops: [p0, p1, p2], isWin: isWin,
                                 payout: Double(drops) / 1_000_000, wins: wins)
    }

    #if DEBUG
    static func mockTxRecords() -> [XrplTxRecord] {
        let now = Date()
        let srv = "rGameServer1XXXXXXXXXXX"
        let plr = "rPlayer1XXXXXXXXXXXXXXX"
        return [
            XrplTxRecord(id: "SLOTWINHASH001", hash: "SLOTWINHASH001AAAA", txType: "Payment",
                         account: srv, destination: plr, amountDrops: 5_000_000, feeDrops: 12,
                         date: now.addingTimeInterval(-180), result: "tesSUCCESS",
                         memoData: "SLOT:0,56,28:WIN", isIncoming: true),
            XrplTxRecord(id: "SLOTBETHASH002", hash: "SLOTBETHASH002BBBB", txType: "Payment",
                         account: plr, destination: srv, amountDrops: 500_000, feeDrops: 12,
                         date: now.addingTimeInterval(-240), result: "tesSUCCESS",
                         memoData: "SLOT:0.5:0", isIncoming: false),
            XrplTxRecord(id: "RLTBETHASH003", hash: "RLTBETHASH003CCCC", txType: "Payment",
                         account: plr, destination: srv, amountDrops: 1_500_000, feeDrops: 12,
                         date: now.addingTimeInterval(-900), result: "tesSUCCESS",
                         memoData: "RLT:R@1.0,N17@0.5:0", isIncoming: false),
            XrplTxRecord(id: "RLTWINHASH004", hash: "RLTWINHASH004DDDD", txType: "Payment",
                         account: srv, destination: plr, amountDrops: 18_000_000, feeDrops: 12,
                         date: now.addingTimeInterval(-840), result: "tesSUCCESS",
                         memoData: "RLT:17:WIN", isIncoming: true),
            XrplTxRecord(id: "RECEIVEHASH005", hash: "RECEIVEHASH005EEEE", txType: "Payment",
                         account: "rSomeSender123456789", destination: plr,
                         amountDrops: 10_000_000, feeDrops: 12,
                         date: now.addingTimeInterval(-3600), result: "tesSUCCESS",
                         memoData: nil, isIncoming: true),
        ]
    }
    #endif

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
        var win          = false
        var resultNumber: Int? = nil

        if text.hasPrefix("SLOT:"), parts.count >= 3 {
            win = parts[2] == "WIN"
        } else if text.hasPrefix("RLT:") {
            if parts.count >= 3 {
                win          = parts[1] == "LOTTO" || parts[2] == "WIN"
                resultNumber = Int(parts[1])   // "17" → 17; "LOTTO" → nil
            }
        } else {
            let cmd = parts[0]
            win = cmd == "WIN" || cmd == "JKPT" || cmd == "LOTO"
        }

        return PendingGameResult(isWin: win, message: win ? xrpStr : "", resultNumber: resultNumber)
    }
}
