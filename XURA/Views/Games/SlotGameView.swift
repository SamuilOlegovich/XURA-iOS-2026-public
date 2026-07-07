import SwiftUI

struct SlotGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    // Reel ViewModels — persist across renders
    @State private var leftReel   = SlotReelViewModel(reelIndex: 0)
    @State private var centerReel = SlotReelViewModel(reelIndex: 1)
    @State private var rightReel  = SlotReelViewModel(reelIndex: 2)

    // Game state
    @State private var phase:      SlotPhase   = .ready
    @State private var betIdx:     Int         = 1          // index into betAmounts
    @State private var spinResult: SlotSpinResult? = nil
    @State private var winLines:   [(payline: SlotPayline, symbol: Int)] = []
    @State private var countdown:  Int         = 10
    @State private var gameBalance: Decimal?   = nil

    @State private var _spinTask:      Task<Void, Never>?
    @State private var _countdownTask: Task<Void, Never>?

    // Layout constants shared with overlay
    private let cellSize = CGSize(width: 90, height: 88)
    private let reelGap:  CGFloat = 8

    private let betAmounts: [Double] = [0.1, 0.5, 1.0, 2.0, 5.0]
    private var currentBet: Double { betAmounts[betIdx] }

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
                ZStack {
                    HStack(spacing: reelGap) {
                        SlotReelView(vm: leftReel)
                        SlotReelView(vm: centerReel)
                        SlotReelView(vm: rightReel)
                    }

                    if !winLines.isEmpty {
                        SlotPaylineOverlay(wins: winLines, cellSize: cellSize, reelGap: reelGap)
                            .frame(
                                width:  cellSize.width * 3 + reelGap * 2,
                                height: cellSize.height * 3
                            )
                    }
                }
                .padding(.horizontal, 20)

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
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { handleBack() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraPurple)
                }
            }
            ToolbarItem(placement: .principal) {
                HStack(spacing: 6) {
                    Text("SLOT MACHINE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadge
                }
            }
        }
        .onAppear { Task { await loadBalance() } }
        .onDisappear { cleanupTasks() }
    }

    // MARK: - Controls panel (idle / stopping)

    private var controlsPanel: some View {
        VStack(spacing: 12) {
            betChips
            spinButton
        }
        .transition(.asymmetric(
            insertion:  .move(edge: .bottom).combined(with: .opacity),
            removal:    .move(edge: .bottom).combined(with: .opacity)
        ))
    }

    private var betChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("BET AMOUNT (XRP)")
                .font(.xuraMicro).tracking(1.2)
                .foregroundColor(.xuraTextTertiary)
            HStack(spacing: 8) {
                ForEach(betAmounts.indices, id: \.self) { i in
                    let amt = betAmounts[i]
                    let label = amt >= 1 ? String(format: "%.0f", amt) : String(amt)
                    Button { betIdx = i } label: {
                        Text(label)
                            .font(.montserrat(12, weight: .semibold))
                            .foregroundColor(.xuraTextPrimary)
                            .frame(maxWidth: .infinity).frame(height: 34)
                            .background(betIdx == i ? Color.xuraPurple.opacity(0.20) : Color.xuraGlassFill)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(betIdx == i ? Color.xuraPurple : Color.xuraGlassBorder,
                                                  lineWidth: 0.8)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!isReady)
                    .animation(.easeInOut(duration: 0.15), value: betIdx)
                }
            }
        }
    }

    private var spinButton: some View {
        Button { tapSpin() } label: {
            ZStack {
                if case .stopping = phase {
                    ProgressView().tint(.xuraBlack)
                } else {
                    let betLabel = currentBet >= 1
                        ? String(format: "%.0f", currentBet)
                        : String(currentBet)
                    Text("SPIN  —  \(betLabel) XRP")
                        .font(.xuraCardTitle)
                        .foregroundColor(isReady ? .xuraBlack : .xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(isReady ? Color.xuraPurple : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!isReady)
        .animation(.easeInOut(duration: 0.2), value: isReady)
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
        guard isReady else { return }
        guard canSpin   else { return }
        phase    = .stopping
        winLines = []

        _spinTask?.cancel()
        _spinTask = Task {
            if UserPrefs.isLiveMode {
                await spinLive()
            } else {
                let result = SlotReelStrip.trialSpin(betAmount: currentBet)
                await stopReelsSequentially(result: result)
            }
        }
    }

    // Placeholder — Phase 5 will wire to XRPL socket
    private func spinLive() async {
        let result = SlotReelStrip.trialSpin(betAmount: currentBet)
        await stopReelsSequentially(result: result)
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
        if UserPrefs.isLiveMode { return coordinator.wallet != nil }
        return true
    }

    private func handleBack() {
        cleanupTasks()
        coordinator.pop()
    }

    private func cleanupTasks() {
        _spinTask?.cancel()
        _countdownTask?.cancel()
        winLines = []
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
