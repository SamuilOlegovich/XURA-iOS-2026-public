import SwiftUI

// MARK: - Confetti

struct ConfettiView: View {
    private struct Flake {
        let xFrac:  CGFloat   // горизонтальная позиция 0…1
        let speed:  CGFloat   // скорость падения пикс/с
        let drift:  CGFloat   // горизонтальный дрейф пикс/с
        let size:   CGFloat
        let rot0:   Double    // начальный угол °
        let rotV:   Double    // скорость вращения °/с
        let color:  Color
        let delay:  Double    // задержка появления с
        let isRect: Bool      // прямоугольник или кружок
    }

    @State private var t0 = Date.now
    private let flakes: [Flake]

    init() {
        let palette: [Color] = [
            Color(red: 1.00, green: 0.84, blue: 0.28),  // gold
            Color(red: 1.00, green: 0.28, blue: 0.35),  // pink
            Color(red: 0.28, green: 0.92, blue: 0.55),  // green
            Color(red: 0.35, green: 0.75, blue: 1.00),  // sky
            Color(red: 1.00, green: 0.55, blue: 0.10),  // orange
            Color(red: 0.90, green: 0.30, blue: 1.00),  // purple
            .white,
        ]
        flakes = (0..<110).map { _ in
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

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let now  = tl.date.timeIntervalSince(t0)
                let loop = size.height + 40
                for f in flakes {
                    let t       = max(0, now - f.delay)
                    let raw     = CGFloat(t) * f.speed
                    let y       = raw.truncatingRemainder(dividingBy: loop) - 20
                    let tCycle  = raw.truncatingRemainder(dividingBy: loop) / f.speed
                    let x       = f.xFrac * size.width + f.drift * tCycle
                    let rot     = f.rot0 + f.rotV * t   // вращение не сбрасывается
                    let h   = f.size / 2
                    var c   = ctx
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
}

// MARK: - WinView

struct WinView: View {
    let message: String
    var onBack: () -> Void

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
                    .padding(.top, 32)
                    .padding(.horizontal, 80)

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

                Spacer()

                XuraCardButton(
                    title: "BACK TO GAMES",
                    subtitle: "Play again",
                    systemIcon: "gamecontroller.fill",
                    color: .xuraGold,
                    action: onBack
                )
                .padding(.bottom, 32)
            }

            ConfettiView()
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
    WinView(message: "+3.5 XRP", onBack: {})
}
