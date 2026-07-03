import SwiftUI

struct SelectGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var btnOffset:   [CGFloat] = [120, 120, 120, 120]
    @State private var btnOpacity:  [Double]  = [0, 0, 0, 0]
    @State private var btnNudge:    [CGFloat] = [0, 0, 0, 0]
    @State private var logoNudgeY:  CGFloat   = 0
    @State private var titleOpacity: Double   = 0
    @State private var titleOffset:  CGFloat  = 12
    @State private var waveLoop:    Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                // Logo receives the nudge from the periodic wave
                XuraLogo(animationDelay: 0.95)
                    .offset(y: logoNudgeY)
                    .padding(.top, 24)
                    .padding(.bottom, 12)

                VStack(spacing: 8) {
                    Text("SELECT GAME")
                        .font(.xuraScreenTitle)
                        .foregroundColor(.xuraTextPrimary)

                    modeBadge
                }
                .opacity(titleOpacity)
                .offset(y: titleOffset)
                .padding(.bottom, 32)

                Spacer()

                VStack(spacing: 12) {
                    gameButton(title: "GUESS THE COLOR",
                               subtitle: "Red or Black?",
                               color: .xuraPink,
                               icon: { ColorGuessIcon() },
                               action: { coordinator.push(.colorGame) })
                    .offset(y: btnOffset[0] + btnNudge[0])
                    .opacity(btnOpacity[0])

                    gameButton(title: "GUESS THE NUMBER",
                               subtitle: "Pick a number 1–36",
                               color: .xuraCyan,
                               icon: { NumberGuessIcon() },
                               action: { coordinator.push(.numberGame) })
                    .offset(y: btnOffset[1] + btnNudge[1])
                    .opacity(btnOpacity[1])

                    gameButton(title: "ROULETTE",
                               subtitle: "Bet on numbers, colors & more",
                               color: .xuraGold,
                               icon: { RouletteWheelIcon() },
                               action: { coordinator.push(.rouletteGame) })
                    .offset(y: btnOffset[2] + btnNudge[2])
                    .opacity(btnOpacity[2])

                    gameButton(title: "SLOT MACHINE",
                               subtitle: "One-armed bandit — coming soon",
                               color: .xuraMagenta,
                               icon: { SlotMachineIcon() },
                               action: { coordinator.push(.slotGame) })
                    .offset(y: btnOffset[3] + btnNudge[3])
                    .opacity(btnOpacity[3])
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            playEntryAnimation()
            startWaveLoop()
        }
        .onDisappear {
            waveLoop?.cancel()
            waveLoop = nil
            resetAll()
        }
    }

    // MARK: - Game button with custom icon

    private func gameButton<Icon: View>(
        title: String, subtitle: String, color: Color,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.xuraCardTitle)
                        .foregroundColor(color)
                    Text(subtitle)
                        .font(.xuraCardSub)
                        .foregroundColor(.xuraTextTertiary)
                }
                Spacer()
                icon()
            }
            .padding(.horizontal, 16)
            .frame(height: 84)
            .xuraActionCard(border: color)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 24)
    }

    // MARK: - Mode badge

    @ViewBuilder
    private var modeBadge: some View {
        let isLive = UserPrefs.isLiveMode
        HStack(spacing: 6) {
            Circle()
                .fill(isLive ? Color.xuraSuccess : Color.xuraWarning)
                .frame(width: 8, height: 8)
            Text(isLive ? "LIVE MODE" : "TRIAL MODE")
                .font(.montserrat(11, weight: .bold))
                .tracking(1.2)
                .foregroundColor(isLive ? .xuraSuccess : .xuraWarning)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background((isLive ? Color.xuraSuccess : Color.xuraWarning).opacity(0.12))
        .clipShape(Capsule())
    }

    // MARK: - Entry animation

    private func playEntryAnimation() {
        guard UserPrefs.animationsEnabled else {
            btnOffset    = [0, 0, 0, 0]
            btnOpacity   = [1, 1, 1, 1]
            btnNudge     = [0, 0, 0, 0]
            titleOpacity = 1
            titleOffset  = 0
            return
        }
        resetAll()
        // Buttons: bottom → top
        let delays: [Double] = [0.42, 0.28, 0.14, 0.00]
        for i in 0..<4 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delays[i]) {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                    btnOffset[i]  = 0
                    btnOpacity[i] = 1
                }
            }
        }
        // Title + badge: after ALL button springs settle (~1.65s) — gentle fade-drift up
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
            withAnimation(.easeInOut(duration: 0.75)) {
                titleOpacity = 1
                titleOffset  = 0
            }
        }
    }

    // MARK: - Periodic wave loop

    private func startWaveLoop() {
        guard UserPrefs.animationsEnabled else { return }
        waveLoop?.cancel()
        waveLoop = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            while !Task.isCancelled {
                await triggerWave()
                try? await Task.sleep(nanoseconds: 4_500_000_000)
            }
        }
    }

    @MainActor
    private func triggerWave() async {
        // Button snaps up (like being hit from below), then falls back with spring overshoot.
        // Next button starts jumping when this one is at its peak — billiard chain effect.
        func jump(_ i: Int) {
            // Phase 1: quick snap upward
            withAnimation(.spring(response: 0.14, dampingFraction: 0.82)) {
                btnNudge[i] = -22
            }
            // Phase 2: fall back after ~100ms (near peak), bounce slightly past 0
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 100_000_000)
                withAnimation(.spring(response: 0.42, dampingFraction: 0.40)) {
                    btnNudge[i] = 0
                }
            }
        }

        // Stagger = 100ms so next button starts just as previous reaches peak
        jump(3)                                        // SLOT — bottom
        try? await Task.sleep(nanoseconds: 100_000_000)
        guard !Task.isCancelled else { return }

        jump(2)                                        // COLOR
        try? await Task.sleep(nanoseconds: 100_000_000)
        guard !Task.isCancelled else { return }

        jump(1)                                        // NUMBER
        try? await Task.sleep(nanoseconds: 100_000_000)
        guard !Task.isCancelled else { return }

        jump(0)                                        // ROULETTE — top

        // Logo gets hit right as ROULETTE peaks
        try? await Task.sleep(nanoseconds: 100_000_000)
        guard !Task.isCancelled else { return }

        withAnimation(.spring(response: 0.14, dampingFraction: 0.78)) { logoNudgeY = -18 }
        try? await Task.sleep(nanoseconds: 120_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(.spring(response: 0.44, dampingFraction: 0.38)) { logoNudgeY = 0 }
    }

    // MARK: - Reset

    private func resetAll() {
        btnOffset    = [120, 120, 120, 120]
        btnOpacity   = [0, 0, 0, 0]
        btnNudge     = [0, 0, 0, 0]
        logoNudgeY   = 0
        titleOpacity = 0
        titleOffset  = 12
    }
}

#Preview {
    SelectGameView()
        .environment(AppCoordinator())
}
