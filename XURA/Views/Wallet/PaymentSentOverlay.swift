import SwiftUI

// MARK: - Coin particles flying upward

struct CoinParticlesView: View {
    private struct Coin {
        let xFrac: CGFloat
        let speed: CGFloat
        let drift: CGFloat
        let size: CGFloat
        let delay: Double
        let color: Color
    }

    @State private var t0 = Date.now
    private let coins: [Coin]

    init() {
        let palette: [Color] = [
            Color(red: 1.00, green: 0.28, blue: 0.35),
            Color(red: 0.35, green: 0.85, blue: 1.00),
            Color(red: 1.00, green: 0.84, blue: 0.28),
            .white.opacity(0.6),
        ]
        coins = (0..<70).map { _ in
            Coin(
                xFrac: .random(in: 0.10...0.90),
                speed: .random(in: 160...360),
                drift: .random(in: -30...30),
                size:  .random(in: 5...13),
                delay: .random(in: 0...2.8),
                color: palette.randomElement()!
            )
        }
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let now = tl.date.timeIntervalSince(t0)
                for c in coins {
                    let t = max(0, now - c.delay)
                    let traveled = CGFloat(t) * c.speed
                    let loop = size.height + 40
                    let fromBottom = traveled.truncatingRemainder(dividingBy: loop)
                    let y = size.height - fromBottom
                    let tCycle = fromBottom / c.speed
                    let x = c.xFrac * size.width + c.drift * tCycle
                    let opacity = Double(1.0 - fromBottom / loop)
                    let h = c.size / 2
                    var g = ctx
                    g.opacity = max(0, opacity)
                    g.translateBy(x: x, y: y)
                    g.fill(
                        Path(ellipseIn: CGRect(x: -h, y: -h, width: c.size, height: c.size)),
                        with: .color(c.color)
                    )
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Overlay

struct PaymentSentOverlay: View {
    let amount: String
    let destination: String
    let onDismiss: () -> Void

    @State private var iconScale: CGFloat = 0.4
    @State private var iconOpacity: Double = 0
    @State private var textOpacity: Double = 0
    @State private var glowRadius: CGFloat = 8

    private var shortDest: String {
        guard destination.count > 14 else { return destination }
        return "\(destination.prefix(6))…\(destination.suffix(6))"
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.opacity(0.97).ignoresSafeArea()

            CoinParticlesView()

            VStack(spacing: 0) {
                // Close button
                HStack {
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 24)
                    .padding(.top, 20)
                }
                .opacity(textOpacity)

                Spacer()

                // Icon
                ZStack {
                    Circle()
                        .fill(Color.xuraPink.opacity(0.12))
                        .frame(width: 112, height: 112)
                    Circle()
                        .stroke(Color.xuraPink.opacity(0.28), lineWidth: 1.5)
                        .frame(width: 112, height: 112)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 44, weight: .medium))
                        .foregroundColor(.xuraPink)
                        .offset(x: 3, y: -3)
                }
                .shadow(color: Color.xuraPink.opacity(0.65), radius: glowRadius, x: 0, y: 0)
                .scaleEffect(iconScale)
                .opacity(iconOpacity)

                // Text
                VStack(spacing: 8) {
                    Text("SENT")
                        .font(.montserrat(48, weight: .bold))
                        .foregroundColor(.xuraTextPrimary)

                    Text("\(amount) XRP")
                        .font(.montserrat(24, weight: .semibold))
                        .foregroundColor(.xuraPink)

                    Text("to \(shortDest)")
                        .font(.xuraMicro)
                        .tracking(0.5)
                        .foregroundColor(.xuraTextTertiary)
                }
                .opacity(textOpacity)
                .padding(.top, 28)

                Spacer()
                Spacer()
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.48, dampingFraction: 0.62)) {
                iconScale   = 1.0
                iconOpacity = 1.0
            }
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                glowRadius = 28
            }
            withAnimation(.easeOut(duration: 0.35).delay(0.22)) {
                textOpacity = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                onDismiss()
            }
        }
        .transition(.opacity)
    }
}
