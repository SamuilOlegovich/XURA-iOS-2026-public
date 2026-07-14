import SwiftUI

// Shown when the LIVE result arrived AFTER the player left SlotGameView.
// Reads PendingSlotResult from AppCoordinator, spins briefly, then reveals.

struct SlotResultView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var leftReel   = SlotReelViewModel(reelIndex: 0)
    @State private var centerReel = SlotReelViewModel(reelIndex: 1)
    @State private var rightReel  = SlotReelViewModel(reelIndex: 2)

    @State private var phase:    RevealPhase = .spinning
    @State private var winLines: [(payline: SlotPayline, symbol: Int)] = []
    @State private var countdown = 10

    @State private var _revealTask:    Task<Void, Never>?
    @State private var _countdownTask: Task<Void, Never>?
    @State private var _tickTask:      Task<Void, Never>?

    private let reelCellH: CGFloat = 88
    private let reelGap:   CGFloat = 8

    private enum RevealPhase { case spinning, result(Bool) }
    private var isResult: Bool { if case .result = phase { return true }; return false }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .top) {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Top bar (54pt — same height as nav bar in SlotSpinView) ────
                HStack {
                    Spacer()
                    Button { HapticManager.tap(); UiSoundPlayer.shared.play(.tap); dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.trailing, 24)
                }
                .frame(height: 54)

                // ── Reel grid — same size and position as SlotSpinView ─────────
                GeometryReader { geo in
                    let cw = (geo.size.width - reelGap * 2) / 3
                    HStack(spacing: reelGap) {
                        SlotReelView(vm: leftReel,   reelW: cw)
                        SlotReelView(vm: centerReel, reelW: cw)
                        SlotReelView(vm: rightReel,  reelW: cw)
                    }
                    .frame(width: geo.size.width, height: reelCellH * 3)
                }
                .frame(height: reelCellH * 3)
                .padding(.horizontal, 24)

                // ── Below reels ───────────────────────────────────────────────
                if case .result(let win) = phase {
                    resultHeader(win: win)
                        .padding(.top, 20)
                        .padding(.horizontal, 24)

                    Spacer()

                    XuraCardButton(
                        title: "BACK TO GAMES",
                        subtitle: "Returning in \(countdown)s",
                        systemIcon: "gamecontroller.fill",
                        color: .xuraGold
                    ) {
                        HapticManager.tap()
                        UiSoundPlayer.shared.play(.tap)
                        _countdownTask?.cancel()
                        goToGames()
                    }
                    .padding(.bottom, 24)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal:   .move(edge: .bottom).combined(with: .opacity)
                    ))
                } else {
                    Spacer(minLength: 16)

                    VStack(spacing: 14) {
                        Text("Revealing result…")
                            .font(.xuraMicro).tracking(1.0)
                            .foregroundColor(.xuraTextTertiary)

                        Button { HapticManager.tap(); UiSoundPlayer.shared.play(.skip); dismiss() } label: {
                            Text("SKIP")
                                .font(.montserrat(13, weight: .semibold))
                                .foregroundColor(.xuraTextTertiary)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 12)
                                .background(Color.xuraGlassFill)
                                .clipShape(Capsule())
                                .overlay(Capsule().strokeBorder(Color.xuraGlassBorder, lineWidth: 0.5))
                        }
                    }
                    .padding(.bottom, 32)
                }
            }

            // ── Particles ──────────────────────────────────────────────────────
            if case .result(let win) = phase {
                Group {
                    if win { ConfettiView() } else { DefeatParticlesView() }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }

            // ── Payline overlay (topmost so particles don't cover it) ──────────
            if !winLines.isEmpty {
                VStack(spacing: 0) {
                    Spacer().frame(height: 54)
                    GeometryReader { geo in
                        SlotPaylineOverlay(wins: winLines, reelGap: reelGap)
                            .frame(width: geo.size.width, height: reelCellH * 3)
                    }
                    .frame(height: reelCellH * 3)
                    .padding(.horizontal, 24)
                    Spacer()
                }
                .allowsHitTesting(false)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.75), value: isResult)
        .onAppear {
            leftReel.startFast()
            centerReel.startFast()
            rightReel.startFast()
            HapticManager.spin()
            UiSoundPlayer.shared.startSlotLoop()
            startRevealSequence()
            _tickTask = Task { @MainActor in
                while true {
                    guard case .spinning = phase, !Task.isCancelled else { break }
                    HapticManager.spinTick()
                    try? await Task.sleep(for: .milliseconds(350))
                }
            }
        }
        .onDisappear { cancelTasks() }
    }

    // MARK: - Result header (text only — button is pinned to bottom of VStack)

    private func resultHeader(win: Bool) -> some View {
        let pending = coordinator.pendingSlotResult
        return VStack(spacing: 6) {
            if win {
                Text("VICTORY")
                    .font(.montserrat(42, weight: .bold))
                    .foregroundStyle(LinearGradient.xuraSignature)
                if let payout = pending?.payout, payout > 0 {
                    Text("+\(formatXRPBalance(Decimal(payout)))")
                        .font(.montserrat(22, weight: .bold))
                        .foregroundStyle(LinearGradient.xuraWin)
                }
            } else {
                Text("DEFEAT")
                    .font(.montserrat(42, weight: .bold))
                    .foregroundStyle(LinearGradient.xuraLost)
                Text("Better luck next time")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .transition(.asymmetric(
            insertion:  .move(edge: .bottom).combined(with: .opacity),
            removal:    .move(edge: .bottom).combined(with: .opacity)
        ))
    }

    // MARK: - Reveal sequence

    private func startRevealSequence() {
        _revealTask?.cancel()
        _revealTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(3000))
            guard !Task.isCancelled else { return }
            await revealResult()
        }
    }

    @MainActor
    private func revealResult() async {
        guard let pending = coordinator.pendingSlotResult,
              pending.stops.count == 3
        else {
            // Fallback: show defeat immediately
            withAnimation { phase = .result(false) }
            startCountdown()
            return
        }

        let m  = SlotReelStrip.buildMatrix(p0: pending.stops[0], p1: pending.stops[1], p2: pending.stops[2])
        let o0 = SlotReelStrip.buildVisualOrder(top: m[0][0], mid: m[1][0], bot: m[2][0])
        let o1 = SlotReelStrip.buildVisualOrder(top: m[0][1], mid: m[1][1], bot: m[2][1])
        let o2 = SlotReelStrip.buildVisualOrder(top: m[0][2], mid: m[1][2], bot: m[2][2])

        // Start audio deceleration in parallel with the reel stop sequence (~5 s)
        UiSoundPlayer.shared.decelerateSlotLoop()

        await leftReel.stop(newVisualOrder: o0)
        HapticManager.reelStop()
        UiSoundPlayer.shared.play(.slotReelStop)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await centerReel.stop(newVisualOrder: o1)
        HapticManager.reelStop()
        UiSoundPlayer.shared.play(.slotReelStop)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await rightReel.stop(newVisualOrder: o2)
        HapticManager.reelStop()
        UiSoundPlayer.shared.play(.slotReelStop)
        UiSoundPlayer.shared.stopSlotLoop()
        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }

        let isWin = pending.isWin
        HapticManager.result(isWin: isWin)
        UiSoundPlayer.shared.play(isWin ? .win : .lose)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { phase = .result(isWin) }

        if isWin {
            leftReel.setHighlightMiddle(true)
            centerReel.setHighlightMiddle(true)
            rightReel.setHighlightMiddle(true)

            let rawWins = pending.wins.isEmpty ? SlotReelStrip.evaluate(matrix: m) : pending.wins
            let sorted  = rawWins.sorted {
                let m0 = SlotSymbol(rawValue: $0.symbol)?.multiplier ?? 0
                let m1 = SlotSymbol(rawValue: $1.symbol)?.multiplier ?? 0
                return m0 < m1
            }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            withAnimation { winLines = sorted }
        }

        startCountdown()
    }

    private func startCountdown() {
        let total = UserPrefs.resultCountdown
        countdown = total
        _countdownTask?.cancel()
        _countdownTask = Task { @MainActor in
            for remaining in stride(from: total - 1, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                countdown = remaining
            }
            guard !Task.isCancelled else { return }
            goToGames()
        }
    }

    // ✕ and SKIP — close overlay, stay on current screen
    private func dismiss() {
        cancelTasks()
        coordinator.pendingSlotResult = nil
    }

    // BACK TO GAMES — same as GameResultOverlay: close + pop to root + switch to Games tab
    private func goToGames() {
        cancelTasks()
        coordinator.pendingSlotResult = nil
        coordinator.popToRoot()
        coordinator.selectedTab = 1
    }

    private func cancelTasks() {
        _revealTask?.cancel()
        _countdownTask?.cancel()
        _tickTask?.cancel()
        winLines = []
        leftReel.cancelSpin()
        centerReel.cancelSpin()
        rightReel.cancelSpin()
        UiSoundPlayer.shared.stopSlotLoop()
    }
}
