import SwiftUI

// MARK: - Defeat particles

struct DefeatParticlesView: View {

    private struct Particle {
        let xFrac:    CGFloat   // стартовая позиция 0…1
        let speed:    CGFloat   // скорость падения пикс/с
        let drift:    CGFloat   // горизонтальный дрейф (дождь наклонный)
        let size:     CGFloat
        let rot0:     Double
        let rotV:     Double    // °/с
        let alpha:    Double
        let delay:    Double
        let kind:     Kind

        enum Kind { case streak, shard }
    }

    private static let shardColors: [Color] = [
        Color(red: 0.70, green: 0.08, blue: 0.18),   // dark red
        Color(red: 0.40, green: 0.10, blue: 0.50),   // dark purple
        Color(red: 0.20, green: 0.20, blue: 0.35),   // dark slate
        Color(red: 0.55, green: 0.10, blue: 0.25),   // crimson
    ]

    @State private var t0 = Date.now
    private let particles: [Particle]

    init() {
        var list: [Particle] = []

        // 55 дождевых струй — тонкие, быстрые, под углом
        for _ in 0..<55 {
            list.append(Particle(
                xFrac:  .random(in: 0...1.2),
                speed:  .random(in: 480...900),
                drift:  .random(in: 55...110),     // наклон вправо
                size:   .random(in: 1.0...2.2),
                rot0:   22,                          // фиксированный угол дождя
                rotV:   0,
                alpha:  .random(in: 0.12...0.38),
                delay:  .random(in: 0...2.0),
                kind:   .streak
            ))
        }

        // 40 осколков — тёмные, крутятся, падают медленнее
        for _ in 0..<40 {
            list.append(Particle(
                xFrac:  .random(in: 0...1),
                speed:  .random(in: 80...220),
                drift:  .random(in: -25...25),
                size:   .random(in: 6...15),
                rot0:   .random(in: 0...360),
                rotV:   .random(in: -180...180),
                alpha:  .random(in: 0.55...0.90),
                delay:  .random(in: 0...3.0),
                kind:   .shard
            ))
        }

        particles = list
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let now  = tl.date.timeIntervalSince(t0)
                let loop = size.height + 40

                for p in particles {
                    let t   = max(0, now - p.delay)
                    let raw = CGFloat(t) * p.speed
                    let y   = raw.truncatingRemainder(dividingBy: loop) - 20
                    let x   = p.xFrac * size.width + p.drift * CGFloat(t)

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
                        let rot = p.rot0 + p.rotV * t
                        c.rotate(by: .degrees(rot))
                        let h   = p.size / 2
                        let idx = Int(p.xFrac * CGFloat(Self.shardColors.count)) % Self.shardColors.count
                        let col = Self.shardColors[idx].opacity(p.alpha)
                        // неправильный пятиугольник — выглядит как осколок
                        var path = Path()
                        path.move(to:    CGPoint(x:  0,    y: -h))
                        path.addLine(to: CGPoint(x:  h,    y: -h * 0.3))
                        path.addLine(to: CGPoint(x:  h * 0.6, y:  h))
                        path.addLine(to: CGPoint(x: -h * 0.6, y:  h))
                        path.addLine(to: CGPoint(x: -h,   y: -h * 0.3))
                        path.closeSubpath()
                        c.fill(path, with: .color(col))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - LostView

struct LostView: View {
    let message: String
    var onBack: () -> Void

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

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

                Spacer()

                XuraCardButton(
                    title: "BACK TO GAMES",
                    subtitle: "Try again",
                    systemIcon: "gamecontroller.fill",
                    color: .xuraGold,
                    action: onBack
                )
                .padding(.bottom, 32)
            }

            DefeatParticlesView()
        }
        .navigationBarBackButtonHidden(true)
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
