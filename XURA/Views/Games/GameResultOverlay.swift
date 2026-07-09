import SwiftUI

struct GameResultOverlay: View {
    @Environment(AppCoordinator.self) private var coordinator
    let result: PendingGameResult

    @State private var showTitle      = false
    @State private var showButton     = false
    @State private var countdown      = 10
    @State private var countdownTask: Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        HapticManager.tap()
                        UiSoundPlayer.shared.play(.tap)
                        countdownTask?.cancel()
                        coordinator.pendingGameResult = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.trailing, 24)
                    .padding(.top, 20)
                }

                Spacer()

                if showTitle {
                    VStack(spacing: 0) {
                        if result.isWin {
                            Image(systemName: "star.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.xuraGold)
                                .shadow(color: Color.xuraGold.opacity(0.6), radius: 20)
                                .padding(.bottom, 20)

                            Text("VICTORY")
                                .font(.montserrat(44, weight: .bold))
                                .foregroundStyle(LinearGradient.xuraSignature)
                        } else {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.xuraPink)
                                .shadow(color: Color.xuraPink.opacity(0.5), radius: 20)
                                .padding(.bottom, 20)

                            Text("DEFEAT")
                                .font(.montserrat(44, weight: .bold))
                                .foregroundStyle(LinearGradient.xuraLost)
                        }

                        if !result.message.isEmpty {
                            Text(result.message)
                                .font(.xuraBody)
                                .foregroundColor(.xuraTextTertiary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .padding(.top, 12)
                        }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                Spacer()

                if showButton {
                    XuraCardButton(
                        title: "BACK TO GAMES",
                        subtitle: "Returning in \(countdown)s",
                        systemIcon: "gamecontroller.fill",
                        color: .xuraGold
                    ) {
                        HapticManager.tap()
                        UiSoundPlayer.shared.play(.tap)
                        countdownTask?.cancel()
                        coordinator.pendingGameResult = nil
                        coordinator.popToRoot()
                        coordinator.selectedTab = 1
                    }
                    .padding(.bottom, 32)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            if result.isWin {
                ConfettiView()
            } else {
                DefeatParticlesView()
            }
        }
        .transition(.opacity)
        .onAppear {
            result.isWin ? HapticManager.win() : HapticManager.lose()
            UiSoundPlayer.shared.play(result.isWin ? .win : .lose)
            let animated = UserPrefs.animationsEnabled
            if animated {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.80)) {
                    showTitle = true
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.80).delay(0.18)) {
                    showButton = true
                }
            } else {
                showTitle  = true
                showButton = true
            }
            startCountdown()
        }
        .onDisappear { countdownTask?.cancel() }
    }

    private func startCountdown() {
        let total = UserPrefs.resultCountdown
        countdown = total
        countdownTask?.cancel()
        countdownTask = Task { @MainActor in
            for remaining in stride(from: total - 1, through: 0, by: -1) {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled else { return }
                countdown = remaining
            }
            guard !Task.isCancelled else { return }
            coordinator.pendingGameResult = nil
            coordinator.popToRoot()
            coordinator.selectedTab = 1
        }
    }
}
