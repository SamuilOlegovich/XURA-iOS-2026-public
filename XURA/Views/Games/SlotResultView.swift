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

    private let cellSize = CGSize(width: 90, height: 88)
    private let reelGap:  CGFloat = 8

    private enum RevealPhase { case spinning, result(Bool) }
    private var isResult: Bool { if case .result = phase { return true }; return false }

    // MARK: - Body

    var body: some View {
        ZStack {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                // Close button
                HStack {
                    Spacer()
                    Button { HapticManager.tap(); dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.trailing, 24).padding(.top, 20)
                }

                Spacer()

                // Reel grid + overlay
                ZStack {
                    HStack(spacing: reelGap) {
                        SlotReelView(vm: leftReel)
                        SlotReelView(vm: centerReel)
                        SlotReelView(vm: rightReel)
                    }
                    if !winLines.isEmpty {
                        SlotPaylineOverlay(wins: winLines, reelGap: reelGap)
                            .frame(
                                width:  cellSize.width * 3 + reelGap * 2,
                                height: cellSize.height * 3
                            )
                    }
                }
                .padding(.horizontal, 20)

                Spacer()

                // Result panel
                if case .result(let win) = phase {
                    resultPanel(win: win)
                        .padding(.bottom, 32)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    Text("Revealing result…")
                        .font(.xuraMicro).tracking(1.0)
                        .foregroundColor(.xuraTextTertiary)
                        .padding(.bottom, 32)
                }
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
        .animation(.spring(response: 0.42, dampingFraction: 0.75), value: isResult)
        .onAppear { startRevealSequence() }
        .onDisappear { cancelTasks() }
    }

    // MARK: - Result panel

    private func resultPanel(win: Bool) -> some View {
        let pending = coordinator.pendingSlotResult

        return VStack(spacing: 14) {
            VStack(spacing: 6) {
                if win {
                    Text("VICTORY")
                        .font(.montserrat(30, weight: .bold))
                        .foregroundStyle(LinearGradient.xuraSignature)
                    if let payout = pending?.payout, payout > 0 {
                        Text("+\(formatXRPBalance(Decimal(payout)))")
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
            }
            .padding(.horizontal, 24)

            XuraCardButton(
                title: "BACK TO GAMES",
                subtitle: "Returning in \(countdown)s",
                systemIcon: "gamecontroller.fill",
                color: .xuraGold
            ) {
                HapticManager.tap()
                _countdownTask?.cancel()
                dismiss()
            }
        }
    }

    // MARK: - Reveal sequence

    private func startRevealSequence() {
        _revealTask?.cancel()
        _revealTask = Task {
            // Brief spin — 1100ms per spec before revealing
            try? await Task.sleep(for: .milliseconds(1100))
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

        await leftReel.stop(newVisualOrder: o0)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await centerReel.stop(newVisualOrder: o1)
        try? await Task.sleep(for: .milliseconds(400))
        guard !Task.isCancelled else { return }
        await rightReel.stop(newVisualOrder: o2)
        try? await Task.sleep(for: .milliseconds(200))
        guard !Task.isCancelled else { return }

        let isWin = pending.isWin
        isWin ? HapticManager.win() : HapticManager.lose()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) { phase = .result(isWin) }

        if isWin {
            leftReel.setHighlightMiddle(true)
            centerReel.setHighlightMiddle(true)
            rightReel.setHighlightMiddle(true)

            let wins = SlotReelStrip.evaluate(matrix: m)
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                withAnimation { winLines = wins }
            }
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
            dismiss()
        }
    }

    private func dismiss() {
        cancelTasks()
        coordinator.pendingSlotResult = nil
    }

    private func cancelTasks() {
        _revealTask?.cancel()
        _countdownTask?.cancel()
        winLines = []
    }
}
