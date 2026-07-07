import SwiftUI

struct SlotGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    // Reel ViewModels — persist across renders
    @State private var leftReel   = SlotReelViewModel(reelIndex: 0)
    @State private var centerReel = SlotReelViewModel(reelIndex: 1)
    @State private var rightReel  = SlotReelViewModel(reelIndex: 2)

    // Game state
    @State private var phase:       SlotPhase = .ready
    @State private var amountStr:   String    = ""
    @State private var spinResult:  SlotSpinResult? = nil
    @State private var winLines:    [(payline: SlotPayline, symbol: Int)] = []
    @State private var countdown:   Int       = 10
    @State private var errorMsg:    String    = ""
    @State private var gameBalance: Decimal?  = nil
    @State private var liveWaiting: Bool      = false
    @State private var showPasswordConfirm    = false

    @FocusState private var amountFocused: Bool

    @State private var _spinTask:      Task<Void, Never>?
    @State private var _countdownTask: Task<Void, Never>?

    private let reelGap:  CGFloat = 8
    private let reelCellH: CGFloat = 88

    private var roundedAmount: Double { parseBetAmount(amountStr) }
    private var validDrops: UInt64? {
        let r = roundedAmount
        guard r >= 0.1, r <= 100 else { return nil }
        return UInt64(r * 1_000_000)
    }
    private var currentBet: Double { roundedAmount }

    private enum SlotPhase { case ready, stopping, result(Bool) }
    private var isReady: Bool { if case .ready = phase { return true }; return false }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .top) {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                GameBalanceBadge(balance: gameBalance, accent: .xuraPurple)
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                // ── Reel grid + payline overlay ───────────────────────────
                // GeometryReader lets each reel fill exactly the same width as the controls panel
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

                // ── Bottom section — swaps between controls and result ─────
                Group {
                    if case .result(let win) = phase, let res = spinResult {
                        resultPanel(win: win, result: res)
                    } else {
                        controlsPanel
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
                .animation(.spring(response: 0.38, dampingFraction: 0.78), value: isReady)
            }

            // Particle effects (non-interactive, drawn on top)
            if case .result(let win) = phase {
                Group {
                    if win { ConfettiView() } else { DefeatParticlesView() }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
        }
        .onTapGesture { amountFocused = false }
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
        .sheet(isPresented: $showPasswordConfirm) {
            PasswordConfirmSheet(
                title: "CONFIRM BET",
                message: "Enter password to place bet"
            ) {
                showPasswordConfirm = false
                startSpin()
            } onCancel: {
                showPasswordConfirm = false
            }
            .presentationDetents([.height(440)])
            .presentationDragIndicator(.visible)
        }
        .onAppear { Task { await loadBalance() } }
        .onDisappear { cleanupTasks() }
    }

    // MARK: - Controls panel (idle / stopping)

    private var controlsPanel: some View {
        VStack(spacing: 12) {
            amountSection
            chipRow

            if !errorMsg.isEmpty {
                Text(errorMsg)
                    .font(.xuraMicro)
                    .foregroundColor(.xuraError)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }

            spinButton

            // LIVE mode — waiting for server
            if liveWaiting {
                Button { tapSkip() } label: {
                    Text("SKIP")
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextTertiary)
                        .padding(.horizontal, 28).padding(.vertical, 10)
                        .background(Color.xuraGlassFill)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(Color.xuraGlassBorder, lineWidth: 0.5))
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: liveWaiting)
        .animation(.easeInOut(duration: 0.2), value: errorMsg)
        .transition(.asymmetric(
            insertion:  .move(edge: .bottom).combined(with: .opacity),
            removal:    .move(edge: .bottom).combined(with: .opacity)
        ))
    }

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("BET AMOUNT (XRP)")
                .font(.xuraMicro).tracking(1.2)
                .foregroundColor(.xuraTextTertiary)

            TextField("", text: $amountStr,
                      prompt: Text("0.0").foregroundColor(.xuraTextTertiary))
                .font(.montserrat(22, weight: .semibold))
                .foregroundColor(.white)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .focused($amountFocused)
                .padding(.horizontal, 16)
                .frame(height: 52)
                .xuraActionCard(border: validDrops != nil ? .xuraPurple : .xuraGlassBorder)
                .onChange(of: amountStr) { _, new in
                    amountStr = sanitizeBetInput(new)
                    errorMsg  = ""
                }
                .disabled(!isReady)
        }
    }

    private var chipRow: some View {
        HStack(spacing: 8) {
            ForEach(["0.1", "0.5", "1.0", "2.0", "5.0"], id: \.self) { chip in
                Button {
                    amountStr     = chip
                    amountFocused = false
                } label: {
                    Text(chip)
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextPrimary)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(roundedAmount == Double(chip)
                                    ? Color.xuraPurple.opacity(0.20)
                                    : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(roundedAmount == Double(chip)
                                              ? Color.xuraPurple
                                              : Color.xuraGlassBorder,
                                              lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!isReady)
                .animation(.easeInOut(duration: 0.15), value: amountStr)
            }
        }
    }

    private var spinButton: some View {
        Button { tapSpin() } label: {
            ZStack {
                if case .stopping = phase {
                    ProgressView().tint(.xuraBlack)
                } else if let _ = validDrops {
                    let label = currentBet >= 1
                        ? String(format: "%.0f", currentBet)
                        : String(format: "%.1f", currentBet)
                    Text("SPIN  —  \(label) XRP")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                } else {
                    Text("SPIN")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canSpin ? Color.xuraPurple : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!canSpin || !isReady)
        .animation(.easeInOut(duration: 0.2), value: canSpin)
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

                // Countdown pill
                Text("\(countdown)s")
                    .font(.montserrat(16, weight: .bold))
                    .foregroundColor(.xuraTextTertiary)
                    .frame(width: 52, height: 52)
                    .background(Color.xuraGlassFill)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.xuraGlassBorder, lineWidth: 1))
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

    // MARK: - Spin

    private func tapSpin() {
        guard isReady, canSpin else { return }
        if UserPrefs.isLiveMode && UserPrefs.confirmBetGame {
            showPasswordConfirm = true
        } else {
            startSpin()
        }
    }

    private func startSpin() {
        phase    = .stopping
        winLines = []
        errorMsg = ""
        amountFocused = false
        _spinTask?.cancel()
        _spinTask = Task {
            if UserPrefs.isLiveMode {
                await spinLive()
            } else {
                let bet    = currentBet
                let result = SlotReelStrip.trialSpin(betAmount: bet)
                UserPrefs.trialBalance -= bet
                if result.payout > 0 { UserPrefs.trialBalance += result.payout }
                gameBalance = Decimal(UserPrefs.trialBalance)
                await stopReelsSequentially(result: result)
            }
        }
    }

    // MARK: - LIVE mode

    @MainActor
    private func spinLive() async {
        guard let wallet = coordinator.wallet else {
            errorMsg = "Wallet not loaded"
            phase    = .ready
            return
        }
        guard let address = UserPrefs.walletAddress else {
            errorMsg = "No wallet address"
            phase    = .ready
            return
        }

        let bet    = currentBet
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
                wallet:               wallet,
                destination:          NetworkConfig.serverSlot,
                destinationTag:       nil,
                amountDrops:          drops,
                feeDrops:             fee,
                sequence:             info.sequence,
                lastLedgerSequence:   ledger + 4,
                memoData:             Data(memo.utf8),
                memoType:             Data("text/plain".utf8)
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
                phase    = .ready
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
                phase    = .ready
            }
        }
    }

    // Parse SLOT:{p0},{p1},{p2}:{WIN|LOSE} from XRPL WebSocket event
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
        let payout = Double(drops) / 1_000_000

        return SlotSpinResult(stops: [p0, p1, p2], matrix: matrix,
                              wins: wins, payout: payout, isWin: isWin)
    }

    @MainActor
    private func snapStopAll() async {
        let idleMatrix = SlotReelStrip.buildMatrix(p0: 0, p1: 0, p2: 0)
        leftReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idleMatrix[0][0], mid: idleMatrix[1][0], bot: idleMatrix[2][0]))
        centerReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idleMatrix[0][1], mid: idleMatrix[1][1], bot: idleMatrix[2][1]))
        rightReel.snapStop(newVisualOrder:
            SlotReelStrip.buildVisualOrder(top: idleMatrix[0][2], mid: idleMatrix[1][2], bot: idleMatrix[2][2]))
    }

    @MainActor
    private func showTimeout() {
        spinResult = SlotSpinResult(stops: [], matrix: [], wins: [], payout: 0, isWin: false)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
            phase = .result(false)
        }
        startCountdown()
    }

    private func tapSkip() {
        liveWaiting = false
        _spinTask?.cancel()
        phase = .ready
        coordinator.startLiveBackgroundWait()
    }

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

    // MARK: - Helpers

    private var canSpin: Bool {
        guard validDrops != nil else { return false }
        if UserPrefs.isLiveMode { return coordinator.wallet != nil }
        return true
    }

    private func handleBack() {
        if liveWaiting {
            coordinator.startLiveBackgroundWait()
        }
        cleanupTasks()
        coordinator.pop()
    }

    private func cleanupTasks() {
        _spinTask?.cancel()
        _countdownTask?.cancel()
        liveWaiting = false
        winLines    = []
    }

    private func loadBalance() async {
        if !UserPrefs.isLiveMode {
            gameBalance = Decimal(UserPrefs.trialBalance)
            return
        }
        guard let address = UserPrefs.walletAddress else { return }
        do {
            gameBalance = try await XrplClient.fetchBalance(address: address)
        } catch XrplError.accountNotFound {
            gameBalance = 0
        } catch {}
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        SlotGameView()
            .environment(AppCoordinator())
    }
}
