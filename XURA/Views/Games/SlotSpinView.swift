import SwiftUI

struct SlotSpinView: View {
    @Environment(AppCoordinator.self) private var coordinator
    let bet: Double

    @State private var leftReel   = SlotReelViewModel(reelIndex: 0)
    @State private var centerReel = SlotReelViewModel(reelIndex: 1)
    @State private var rightReel  = SlotReelViewModel(reelIndex: 2)

    @State private var phase:       SpinPhase = .spinning
    @State private var spinResult:  SlotSpinResult? = nil
    @State private var trialResult: SlotSpinResult? = nil   // stored early for SKIP
    @State private var winLines:    [(payline: SlotPayline, symbol: Int)] = []
    @State private var countdown:   Int  = 10
    @State private var liveWaiting: Bool = false
    @State private var errorMsg:    String = ""

    @State private var _spinTask:      Task<Void, Never>?
    @State private var _countdownTask: Task<Void, Never>?

    private let reelGap:   CGFloat = 8
    private let reelCellH: CGFloat = 88

    private enum SpinPhase { case spinning, result(Bool) }
    private var isResult: Bool { if case .result = phase { return true }; return false }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .top) {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer().frame(height: 8)

                // ── Reel grid (matches controls padding = 24) ───────────────
                GeometryReader { geo in
                    let cw = (geo.size.width - reelGap * 2) / 3
                    let ch = reelCellH
                    ZStack {
                        HStack(spacing: reelGap) {
                            SlotReelView(vm: leftReel,   reelW: cw)
                            SlotReelView(vm: centerReel, reelW: cw)
                            SlotReelView(vm: rightReel,  reelW: cw)
                        }
                        if !winLines.isEmpty {
                            SlotPaylineOverlay(
                                wins: winLines,
                                cellSize: CGSize(width: cw, height: ch),
                                reelGap: reelGap
                            )
                            .frame(width: geo.size.width, height: ch * 3)
                        }
                    }
                    .frame(width: geo.size.width, height: ch * 3)
                }
                .frame(height: reelCellH * 3)
                .padding(.horizontal, 24)

                Spacer(minLength: 16)

                // ── Bottom: waiting indicator OR result panel ────────────────
                Group {
                    if case .result(let win) = phase, let res = spinResult {
                        resultPanel(win: win, result: res)
                    } else {
                        waitingPanel
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
                .animation(.spring(response: 0.42, dampingFraction: 0.78), value: isResult)
            }

            // Particles
            if case .result(let win) = phase {
                Group {
                    if win { ConfettiView() } else { DefeatParticlesView() }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { handleBack() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraPurple)
                }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("SLOT MACHINE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadge
                }
            }
        }
        .onAppear {
            leftReel.startFast()
            centerReel.startFast()
            rightReel.startFast()
            _spinTask = Task { await runSpin() }
        }
        .onDisappear { cleanup() }
    }

    // MARK: - Waiting panel

    // SKIP is always visible while spinning:
    // • TRIAL — snap-stops reels at the pre-computed result immediately
    // • LIVE  — cancels the wait and hands off to coordinator (same as other flashers)
    private var canSkip: Bool {
        UserPrefs.isLiveMode ? liveWaiting : (trialResult != nil)
    }

    private var waitingPanel: some View {
        VStack(spacing: 14) {
            if liveWaiting {
                Text("WAITING FOR RESULT")
                    .font(.xuraMicro).tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
            } else {
                ProgressView()
                    .tint(.xuraPurple)
                    .scaleEffect(1.3)
            }

            Button { tapSkip() } label: {
                Text("SKIP")
                    .font(.montserrat(12, weight: .semibold))
                    .foregroundColor(.xuraTextTertiary)
                    .padding(.horizontal, 28).padding(.vertical, 10)
                    .background(Color.xuraGlassFill)
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(Color.xuraGlassBorder, lineWidth: 0.5))
            }
            .opacity(canSkip ? 1 : 0)
            .allowsHitTesting(canSkip)

            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .font(.xuraMicro)
                    .foregroundColor(.xuraError)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(minHeight: 80)
        .animation(.easeInOut(duration: 0.2), value: liveWaiting)
        .animation(.easeInOut(duration: 0.2), value: canSkip)
        .animation(.easeInOut(duration: 0.2), value: errorMsg)
        .transition(.asymmetric(
            insertion:  .move(edge: .bottom).combined(with: .opacity),
            removal:    .move(edge: .bottom).combined(with: .opacity)
        ))
    }

    // MARK: - Result panel

    private func resultPanel(win: Bool, result: SlotSpinResult) -> some View {
        VStack(spacing: 14) {
            if win {
                Text("VICTORY")
                    .font(.montserrat(30, weight: .bold))
                    .foregroundStyle(LinearGradient.xuraSignature)
                if result.payout > 0 {
                    Text("+\(formatXRPBalance(Decimal(result.payout)))")
                        .font(.montserrat(15, weight: .semibold))
                        .foregroundColor(.xuraGold)
                }
            } else {
                Text("DEFEAT")
                    .font(.montserrat(30, weight: .bold))
                    .foregroundStyle(LinearGradient.xuraLost)
                Text("Better luck next time")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
            }

            HStack(spacing: 12) {
                Button { handleBack() } label: {
                    Text("BACK")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                        .frame(height: 52).frame(maxWidth: .infinity)
                        .background(win ? Color.xuraGold : Color.xuraPink)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)

                Text("\(countdown)s")
                    .font(.montserrat(16, weight: .bold))
                    .foregroundColor(.xuraTextTertiary)
                    .frame(width: 52, height: 52)
                    .background(Color.xuraGlassFill)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.xuraGlassBorder, lineWidth: 1))
            }
        }
        .transition(.asymmetric(
            insertion:  .move(edge: .bottom).combined(with: .opacity),
            removal:    .move(edge: .bottom).combined(with: .opacity)
        ))
    }

    // MARK: - Mode badge

    private var modeBadge: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 4) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 5, height: 5)
            Text(live ? "LIVE" : "TRIAL")
                .font(.montserrat(9, weight: .bold)).tracking(0.8)
                .foregroundColor(live ? .xuraSuccess : .xuraWarning)
        }
    }

    // MARK: - Spin logic

    @MainActor
    private func runSpin() async {
        if !UserPrefs.isLiveMode {
            let result = SlotReelStrip.trialSpin(betAmount: bet)
            UserPrefs.trialBalance -= bet
            if result.payout > 0 { UserPrefs.trialBalance += result.payout }
            trialResult = result   // stored now so SKIP can use it immediately
            try? await Task.sleep(for: .milliseconds(1400))
            guard !Task.isCancelled else { return }
            await stopReelsSequentially(result: result)
        } else {
            await spinLive()
        }
    }

    @MainActor
    private func spinLive() async {
        guard let wallet = coordinator.wallet else {
            errorMsg = "Wallet not loaded"
            return
        }
        guard let address = UserPrefs.walletAddress else {
            errorMsg = "No wallet address"
            return
        }

        let xrpFmt = bet.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(bet))"
            : String(format: "%.1f", bet)
        let drops = UInt64(bet * 1_000_000)
        let memo  = "SLOT:\(xrpFmt):\(UserPrefs.referralCode)"

        do {
            try await XrplWebSocket.shared.connect(subscribeAccount: address)

            async let infoTask   = XrplClient.fetchAccountInfo(address: wallet.address)
            async let feeTask    = XrplClient.fetchFee()
            async let ledgerTask = XrplClient.fetchCurrentLedgerIndex()
            let (info, fee, ledger) = try await (infoTask, feeTask, ledgerTask)

            let params = XrplTxSigner.PaymentParams(
                wallet:             wallet,
                destination:        NetworkConfig.serverSlot,
                destinationTag:     nil,
                amountDrops:        drops,
                feeDrops:           fee,
                sequence:           info.sequence,
                lastLedgerSequence: ledger + 4,
                memoData:           Data(memo.utf8),
                memoType:           Data("text/plain".utf8)
            )
            let blob = try XrplTxSigner.sign(params)
            _ = try await XrplClient.submit(txBlob: blob)

            liveWaiting = true
            let event = try await XrplWebSocket.shared.waitForPayment(
                timeout: TimeInterval(UserPrefs.betTimeout)
            )
            liveWaiting = false

            if let result = parseLiveResult(event) {
                await stopReelsSequentially(result: result)
            } else {
                errorMsg = "Could not parse server response"
            }

        } catch is CancellationError {
            liveWaiting = false
        } catch {
            liveWaiting = false
            let msg = error.localizedDescription
            if msg.contains("Timeout") || msg.contains("timeout") {
                await snapStopAll()
                showTimeout()
            } else {
                errorMsg = msg
            }
        }
    }

    // Parse SLOT:{p0},{p1},{p2}:{WIN|LOSE}
    private func parseLiveResult(_ event: [String: Any]) -> SlotSpinResult? {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased()
        else { return nil }

        let parts = text.components(separatedBy: ":")
        guard parts.count >= 3, parts[0] == "SLOT" else { return nil }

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

        return SlotSpinResult(stops: [p0, p1, p2], matrix: matrix,
                              wins: wins, payout: Double(drops) / 1_000_000, isWin: isWin)
    }

    // MARK: - Reel control

    @MainActor
    private func stopReelsSequentially(result: SlotSpinResult) async {
        let m  = result.matrix
        let o0 = SlotReelStrip.buildVisualOrder(top: m[0][0], mid: m[1][0], bot: m[2][0])
        let o1 = SlotReelStrip.buildVisualOrder(top: m[0][1], mid: m[1][1], bot: m[2][1])
        let o2 = SlotReelStrip.buildVisualOrder(top: m[0][2], mid: m[1][2], bot: m[2][2])

        await leftReel.stop(newVisualOrder: o0)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await centerReel.stop(newVisualOrder: o1)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await rightReel.stop(newVisualOrder: o2)
        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }

        showResult(result)
    }

    @MainActor
    private func snapStopAll() async {
        let idle = SlotReelStrip.buildMatrix(p0: 0, p1: 0, p2: 0)
        leftReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idle[0][0], mid: idle[1][0], bot: idle[2][0]))
        centerReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idle[0][1], mid: idle[1][1], bot: idle[2][1]))
        rightReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idle[0][2], mid: idle[1][2], bot: idle[2][2]))
    }

    @MainActor
    private func showResult(_ result: SlotSpinResult) {
        spinResult = result
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
            phase = .result(result.isWin)
        }

        if result.isWin {
            leftReel.setHighlightMiddle(true)
            centerReel.setHighlightMiddle(true)
            rightReel.setHighlightMiddle(true)

            Task {
                try? await Task.sleep(for: .milliseconds(350))
                withAnimation { winLines = result.wins }
            }
        }

        startCountdown()
    }

    @MainActor
    private func showTimeout() {
        spinResult = SlotSpinResult(stops: [], matrix: [], wins: [], payout: 0, isWin: false)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
            phase = .result(false)
        }
        startCountdown()
    }

    // MARK: - Countdown / navigation

    private func startCountdown() {
        countdown = 10
        _countdownTask?.cancel()
        _countdownTask = Task { @MainActor in
            for remaining in stride(from: 9, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                countdown = remaining
            }
            handleBack()
        }
    }

    private func tapSkip() {
        _spinTask?.cancel()

        if !UserPrefs.isLiveMode {
            // TRIAL: result already computed — snap-stop reels and show it immediately
            guard let result = trialResult else { cleanup(); coordinator.pop(); return }
            let m  = result.matrix
            let o0 = SlotReelStrip.buildVisualOrder(top: m[0][0], mid: m[1][0], bot: m[2][0])
            let o1 = SlotReelStrip.buildVisualOrder(top: m[0][1], mid: m[1][1], bot: m[2][1])
            let o2 = SlotReelStrip.buildVisualOrder(top: m[0][2], mid: m[1][2], bot: m[2][2])
            leftReel.snapStop(newVisualOrder: o0)
            centerReel.snapStop(newVisualOrder: o1)
            rightReel.snapStop(newVisualOrder: o2)
            showResult(result)
        } else {
            // LIVE: hand off to coordinator — SlotResultView reveals when response arrives
            liveWaiting = false
            coordinator.startLiveBackgroundWait()
            cleanup()
            coordinator.pop()
        }
    }

    private func handleBack() {
        if liveWaiting {
            coordinator.startLiveBackgroundWait()
        }
        cleanup()
        coordinator.pop()
    }

    private func cleanup() {
        _spinTask?.cancel()
        _countdownTask?.cancel()
        liveWaiting = false
        winLines    = []
        leftReel.cancelSpin()
        centerReel.cancelSpin()
        rightReel.cancelSpin()
    }
}

#Preview {
    NavigationStack {
        SlotSpinView(bet: 0.5)
            .environment(AppCoordinator())
    }
}
