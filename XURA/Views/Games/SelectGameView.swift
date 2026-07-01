import SwiftUI

struct SelectGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    // Per-button: slide offset Y (start below screen) + opacity
    @State private var btnOffset:   [CGFloat] = [120, 120, 120]
    @State private var btnOpacity:  [Double]  = [0, 0, 0]
    // Logo bounce after buttons finish rising
    @State private var logoScale:   CGFloat   = 1.0
    @State private var logoBounced  = false

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                // Logo — bounces up after the wave
                XuraLogo()
                    .scaleEffect(logoScale)
                    .padding(.top, 24)
                    .padding(.bottom, 12)

                Text("SELECT GAME")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                modeBadge
                    .padding(.bottom, 32)

                Spacer()

                // Buttons — slide up as wave (bottom → top)
                VStack(spacing: 12) {
                    XuraCardButton(
                        title: "ROULETTE",
                        subtitle: "Bet on numbers, colors & more",
                        systemIcon: "circle.grid.cross.fill",
                        color: .xuraGold
                    ) { coordinator.push(.rouletteGame) }
                    .offset(y: btnOffset[0])
                    .opacity(btnOpacity[0])

                    XuraCardButton(
                        title: "GUESS THE NUMBER",
                        subtitle: "Pick a number 1–36",
                        systemIcon: "number.circle.fill",
                        color: .xuraCyan
                    ) { coordinator.push(.numberGame) }
                    .offset(y: btnOffset[1])
                    .opacity(btnOpacity[1])

                    XuraCardButton(
                        title: "GUESS THE COLOR",
                        subtitle: "Red or Black?",
                        systemIcon: "circle.lefthalf.filled",
                        color: .xuraPink
                    ) { coordinator.push(.colorGame) }
                    .offset(y: btnOffset[2])
                    .opacity(btnOpacity[2])
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { playWaveAnimation() }
        .onDisappear { resetAnimation() }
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

    // MARK: - Animation

    private func resetAnimation() {
        btnOffset  = [120, 120, 120]
        btnOpacity = [0, 0, 0]
        logoScale  = 1.0
        logoBounced = false
    }

    private func playWaveAnimation() {
        resetAnimation()

        // Wave: buttons rise bottom → top with stagger (each 0.10s apart)
        // Button 0 = bottom card (ROULETTE) rises first
        let delays: [Double] = [0.05, 0.18, 0.31]

        for i in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delays[i]) {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                    btnOffset[i]  = 0
                    btnOpacity[i] = 1
                }
            }
        }

        // Logo bounce AFTER the last button finishes rising
        let lastDelay = delays[2] + 0.38  // spring settles in ~0.38s
        DispatchQueue.main.asyncAfter(deadline: .now() + lastDelay) {
            // Quick compress then spring up
            withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) {
                logoScale = 0.88
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.45)) {
                    logoScale = 1.0
                }
            }
        }
    }
}

#Preview {
    SelectGameView()
        .environment(AppCoordinator())
}
