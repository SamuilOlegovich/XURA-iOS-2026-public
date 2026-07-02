import SwiftUI

struct SelectGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var btnOffset:  [CGFloat] = [120, 120, 120]
    @State private var btnOpacity: [Double]  = [0, 0, 0]
    @State private var btnNudge:   [CGFloat] = [0, 0, 0]   // periodic wave: Y jump (negative = up)
    @State private var logoNudgeY: CGFloat   = 0            // logo Y nudge from wave
    @State private var waveLoop:   Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                // Logo receives the nudge from the periodic wave
                XuraLogo(animationDelay: 0.48)
                    .offset(y: logoNudgeY)
                    .padding(.top, 24)
                    .padding(.bottom, 12)

                Text("SELECT GAME")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                modeBadge
                    .padding(.bottom, 32)

                Spacer()

                VStack(spacing: 12) {
                    XuraCardButton(
                        title: "ROULETTE",
                        subtitle: "Bet on numbers, colors & more",
                        systemIcon: "circle.grid.cross.fill",
                        color: .xuraGold
                    ) { coordinator.push(.rouletteGame) }
                    .offset(y: btnOffset[0] + btnNudge[0])
                    .opacity(btnOpacity[0])

                    XuraCardButton(
                        title: "GUESS THE NUMBER",
                        subtitle: "Pick a number 1–36",
                        systemIcon: "number.circle.fill",
                        color: .xuraCyan
                    ) { coordinator.push(.numberGame) }
                    .offset(y: btnOffset[1] + btnNudge[1])
                    .opacity(btnOpacity[1])

                    XuraCardButton(
                        title: "GUESS THE COLOR",
                        subtitle: "Red or Black?",
                        systemIcon: "circle.lefthalf.filled",
                        color: .xuraPink
                    ) { coordinator.push(.colorGame) }
                    .offset(y: btnOffset[2] + btnNudge[2])
                    .opacity(btnOpacity[2])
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
        resetAll()
        // Wave bottom → top: COLOR[2] first, NUMBER[1] second, ROULETTE[0] last
        let delays: [Double] = [0.31, 0.18, 0.05]
        for i in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delays[i]) {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                    btnOffset[i]  = 0
                    btnOpacity[i] = 1
                }
            }
        }
        // Logo pops in at 0.48s via XuraLogo(animationDelay: 0.48)
    }

    // MARK: - Periodic wave loop

    private func startWaveLoop() {
        waveLoop?.cancel()
        waveLoop = Task { @MainActor in
            // Wait for entry animation to fully settle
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
        jump(2)                                        // COLOR — bottom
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
        btnOffset  = [120, 120, 120]
        btnOpacity = [0, 0, 0]
        btnNudge   = [0, 0, 0]
        logoNudgeY = 0
    }
}

#Preview {
    SelectGameView()
        .environment(AppCoordinator())
}
