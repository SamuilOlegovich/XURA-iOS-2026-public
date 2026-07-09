import SwiftUI

// MARK: - Defeat particles

struct DefeatParticlesView: View {

    private struct Particle {
        let xFrac:  CGFloat
        let speed:  CGFloat
        let drift:  CGFloat
        let size:   CGFloat
        let rot0:   Double
        let rotV:   Double
        let alpha:  Double
        let delay:  Double
        let kind:   Kind
        enum Kind { case streak, shard }
    }

    private static let shardColors: [Color] = [
        Color(red: 0.70, green: 0.08, blue: 0.18),
        Color(red: 0.40, green: 0.10, blue: 0.50),
        Color(red: 0.20, green: 0.20, blue: 0.35),
        Color(red: 0.55, green: 0.10, blue: 0.25),
    ]

    @State private var t0        = Date.now
    @State private var particles = Self.makeParticles()

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let now  = tl.date.timeIntervalSince(t0)
                let loop = Double(size.height) + 40

                for p in particles {
                    let elapsed = max(0, now - p.delay)
                    let period  = loop / Double(p.speed)
                    let tLoop   = elapsed.truncatingRemainder(dividingBy: period)
                    let y       = CGFloat(tLoop) * p.speed - 20
                    let x       = p.xFrac * size.width + p.drift * CGFloat(tLoop)

                    var c = ctx
                    c.translateBy(x: x, y: y)

                    switch p.kind {
                    case .streak:
                        c.rotate(by: .degrees(p.rot0))
                        let streakH = p.size * 22
                        c.fill(
                            Path(CGRect(x: -p.size / 2, y: 0, width: p.size, height: streakH)),
                            with: .color(Color(red: 0.45, green: 0.20, blue: 0.60).opacity(p.alpha))
                        )
                    case .shard:
                        c.rotate(by: .degrees(p.rot0 + p.rotV * tLoop))
                        let h   = p.size / 2
                        let idx = Int(p.xFrac * CGFloat(Self.shardColors.count)) % Self.shardColors.count
                        var path = Path()
                        path.move(to:    CGPoint(x:  0,        y: -h))
                        path.addLine(to: CGPoint(x:  h,        y: -h * 0.3))
                        path.addLine(to: CGPoint(x:  h * 0.6,  y:  h))
                        path.addLine(to: CGPoint(x: -h * 0.6,  y:  h))
                        path.addLine(to: CGPoint(x: -h,        y: -h * 0.3))
                        path.closeSubpath()
                        c.fill(path, with: .color(Self.shardColors[idx].opacity(p.alpha)))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private static func makeParticles() -> [Particle] {
        var list: [Particle] = []
        for _ in 0..<55 {
            list.append(Particle(
                xFrac: .random(in: 0...1.2), speed: .random(in: 480...900),
                drift: .random(in: 55...110), size: .random(in: 1.0...2.2),
                rot0: 22, rotV: 0, alpha: .random(in: 0.12...0.38),
                delay: .random(in: 0...2.0), kind: .streak
            ))
        }
        for _ in 0..<40 {
            list.append(Particle(
                xFrac: .random(in: 0...1), speed: .random(in: 80...220),
                drift: .random(in: -25...25), size: .random(in: 6...15),
                rot0: .random(in: 0...360), rotV: .random(in: -180...180),
                alpha: .random(in: 0.55...0.90), delay: .random(in: 0...3.0),
                kind: .shard
            ))
        }
        return list
    }
}

// MARK: - LostView

struct LostView: View {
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
                Spacer()

                if showTitle {
                    VStack(spacing: 0) {
                        Image(systemName: "xmark.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 120, height: 120)
                            .foregroundColor(.xuraPink)
                            .padding(.bottom, 24)

                        gradientText("DEFEAT", gradient: .xuraLost, size: 36)

                        if !message.isEmpty {
                            Text(message)
                                .font(.xuraBody)
                                .foregroundColor(.xuraTextTertiary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .padding(.top, 20)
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

            DefeatParticlesView()
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            HapticManager.lose()
            UiSoundPlayer.shared.play(.lose)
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
    LostView(message: "-1.0 XRP", onBack: {})
}
