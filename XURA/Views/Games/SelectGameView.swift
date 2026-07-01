import SwiftUI

struct SelectGameView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var bounceOffsets: [CGFloat] = [0, 0, 0]

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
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
                    .offset(y: bounceOffsets[0])

                    XuraCardButton(
                        title: "GUESS THE NUMBER",
                        subtitle: "Pick a number 1–36",
                        systemIcon: "number.circle.fill",
                        color: .xuraCyan
                    ) { coordinator.push(.numberGame) }
                    .offset(y: bounceOffsets[1])

                    XuraCardButton(
                        title: "GUESS THE COLOR",
                        subtitle: "Red or Black?",
                        systemIcon: "circle.lefthalf.filled",
                        color: .xuraPink
                    ) { coordinator.push(.colorGame) }
                    .offset(y: bounceOffsets[2])
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { startBounce() }
        .onDisappear { bounceOffsets = [0, 0, 0] }
    }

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

    private func startBounce() {
        func bounce(index: Int, delay: Double) {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeOut(duration: 0.25)) { bounceOffsets[index] = -20 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) {
                        bounceOffsets[index] = 0
                    }
                }
            }
        }

        func cycle(after: Double) {
            bounce(index: 0, delay: after)
            bounce(index: 1, delay: after + 0.1)
            bounce(index: 2, delay: after + 0.2)
            DispatchQueue.main.asyncAfter(deadline: .now() + after + 3.5) { cycle(after: 0) }
        }

        cycle(after: 0.5)
    }
}

#Preview {
    SelectGameView()
        .environment(AppCoordinator())
}
