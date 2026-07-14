import SwiftUI

// Shown when a LIVE roulette result arrives after the player left the game.
// Spins the wheel freely for ~2 s, then decelerates to the result number,
// then reveals win/loss with full sound + haptics — same feel as the live game.

struct RouletteResultView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var targetNumber:   Int?         = nil
    @State private var phase:          RevealPhase  = .spinning
    @State private var countdown                    = 10

    @State private var _triggerTask:   Task<Void, Never>?
    @State private var _countdownTask: Task<Void, Never>?

    private enum RevealPhase { case spinning, result(Bool) }
    private var isResult: Bool { if case .result = phase { return true }; return false }

    // MARK: - Body

    var body: some View {
        ZStack(alignment: .top) {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Top bar ──────────────────────────────────────────────────────
                HStack {
                    Spacer()
                    Button {
                        HapticManager.tap()
                        UiSoundPlayer.shared.play(.tap)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.trailing, 24)
                }
                .frame(height: 54)

                // ── Wheel ─────────────────────────────────────────────────────────
                RouletteWheelSpinner(targetNumber: targetNumber) { _ in
                    onWheelStopped()
                }
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 32)

                // ── Below wheel ───────────────────────────────────────────────────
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

                        Button {
                            HapticManager.tap()
                            UiSoundPlayer.shared.play(.skip)
                            dismiss()
                        } label: {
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

            // ── Particles ──────────────────────────────────────────────────────────
            if case .result(let win) = phase {
                Group {
                    if win { ConfettiView() } else { DefeatParticlesView() }
                }
                .allowsHitTesting(false)
                .ignoresSafeArea()
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.75), value: isResult)
        .transition(.opacity)
        .onAppear { startTriggerSequence() }
        .onDisappear { cancelTasks() }
    }

    // MARK: - Result header

    private func resultHeader(win: Bool) -> some View {
        VStack(spacing: 6) {
            if win {
                Text("VICTORY")
                    .font(.montserrat(42, weight: .bold))
                    .foregroundStyle(LinearGradient.xuraSignature)
                if let msg = coordinator.pendingGameResult?.message, !msg.isEmpty {
                    Text(msg)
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

    // MARK: - Spin trigger

    private func startTriggerSequence() {
        _triggerTask?.cancel()
        _triggerTask = Task { @MainActor in
            // Idle spin for 2 seconds, then set target to trigger landFrom()
            try? await Task.sleep(for: .milliseconds(2000))
            guard !Task.isCancelled else { return }
            targetNumber = coordinator.pendingGameResult?.resultNumber
        }
    }

    // MARK: - Wheel stopped callback

    @MainActor
    private func onWheelStopped() {
        guard let pending = coordinator.pendingGameResult else { return }
        let isWin = pending.isWin
        HapticManager.result(isWin: isWin)
        UiSoundPlayer.shared.play(isWin ? .win : .lose)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.75)) {
            phase = .result(isWin)
        }
        startCountdown()
    }

    // MARK: - Countdown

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
        coordinator.pendingGameResult = nil
    }

    // BACK TO GAMES — close + pop to root + switch to Games tab
    private func goToGames() {
        cancelTasks()
        coordinator.pendingGameResult = nil
        coordinator.popToRoot()
        coordinator.selectedTab = 1
    }

    private func cancelTasks() {
        _triggerTask?.cancel()
        _countdownTask?.cancel()
    }
}
