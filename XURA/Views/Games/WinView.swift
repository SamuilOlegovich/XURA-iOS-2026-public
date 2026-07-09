import SwiftUI

// MARK: - Confetti

struct ConfettiView: View {
    private struct Flake {
        let xFrac:  CGFloat
        let speed:  CGFloat
        let drift:  CGFloat
        let size:   CGFloat
        let rot0:   Double
        let rotV:   Double
        let color:  Color
        let delay:  Double
        let isRect: Bool
    }

    private static let palette: [Color] = [
        Color(red: 1.00, green: 0.84, blue: 0.28),
        Color(red: 1.00, green: 0.28, blue: 0.35),
        Color(red: 0.28, green: 0.92, blue: 0.55),
        Color(red: 0.35, green: 0.75, blue: 1.00),
        Color(red: 1.00, green: 0.55, blue: 0.10),
        Color(red: 0.90, green: 0.30, blue: 1.00),
        .white,
    ]

    @State private var t0    = Date.now
    @State private var flakes = Self.makeFlakes()

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let now  = tl.date.timeIntervalSince(t0)
                let loop = Double(size.height) + 40
                for f in flakes {
                    let elapsed = max(0, now - f.delay)
                    let period  = loop / Double(f.speed)
                    let tLoop   = elapsed.truncatingRemainder(dividingBy: period)
                    let y       = CGFloat(tLoop) * f.speed - 20
                    let x       = f.xFrac * size.width + f.drift * CGFloat(tLoop)
                    let rot     = f.rot0 + f.rotV * elapsed
                    let h       = f.size / 2
                    var c = ctx
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .degrees(rot))
                    if f.isRect {
                        c.fill(Path(CGRect(x: -h, y: -h * 0.35, width: f.size, height: f.size * 0.35)),
                               with: .color(f.color))
                    } else {
                        c.fill(Path(ellipseIn: CGRect(x: -h, y: -h, width: f.size, height: f.size)),
                               with: .color(f.color))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static func makeFlakes() -> [Flake] {
        (0..<110).map { _ in
            Flake(
                xFrac:  .random(in: 0.02...0.98),
                speed:  .random(in: 150...420),
                drift:  .random(in: -40...40),
                size:   .random(in: 7...16),
                rot0:   .random(in: 0...360),
                rotV:   .random(in: -260...260),
                color:  palette.randomElement()!,
                delay:  .random(in: 0...3.5),
                isRect: Bool.random()
            )
        }
    }
}

// MARK: - WinView

struct WinView: View {
    let message: String
    var onBack: () -> Void

    @State private var showTitle         = false
    @State private var showButton        = false
    @State private var countdown         = 10
    @State private var countdownTask:    Task<Void, Never>? = nil

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
                    .padding(.top, 32)
                    .padding(.horizontal, 80)

                if showTitle {
                    VStack(spacing: 0) {
                        gradientText("VICTORY", gradient: .xuraSignature, size: 44)
                            .padding(.top, 12)

                        if !message.isEmpty {
                            Text(message)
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
                        onBack()
                    }
                    .padding(.bottom, 32)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }

            ConfettiView()
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            HapticManager.win()
            UiSoundPlayer.shared.play(.win)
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
            onBack()
        }
    }

    private func gradientText(_ text: String, gradient: LinearGradient, size: CGFloat) -> some View {
        Text(text)
            .font(.montserrat(size, weight: .bold))
            .overlay(gradient.mask(Text(text).font(.montserrat(size, weight: .bold))))
    }
}

#Preview {
    WinView(message: "+3.5 XRP", onBack: {})
}
