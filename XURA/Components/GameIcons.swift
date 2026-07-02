import SwiftUI

// MARK: - Roulette wheel icon

struct RouletteWheelIcon: View {
    var body: some View {
        ZStack {
            // Outer wheel — angular gradient simulates alternating red/black/green slots
            Circle()
                .fill(AngularGradient(
                    colors: [
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        .green,
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        .green,
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                        Color(red:0.75,green:0.06,blue:0.06), Color(white:0.07),
                    ],
                    center: .center
                ))
                .frame(width: 54, height: 54)

            // Gold rim + glow
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.xuraGold, Color.xuraGold.opacity(0.5), Color.xuraGold],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    lineWidth: 2.5
                )
                .frame(width: 54, height: 54)
                .shadow(color: Color.xuraGold.opacity(0.55), radius: 6)

            // Inner dark disc
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(white: 0.16), Color(white: 0.07)],
                        center: .center, startRadius: 0, endRadius: 14
                    )
                )
                .frame(width: 30, height: 30)

            // Spokes
            ForEach(0..<8, id: \.self) { i in
                Rectangle()
                    .fill(Color.xuraGold.opacity(0.35))
                    .frame(width: 1, height: 11)
                    .offset(y: -19)
                    .rotationEffect(.degrees(Double(i) * 45))
            }

            // Centre hub
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white, Color.xuraGold],
                        center: .topLeading, startRadius: 0, endRadius: 7
                    )
                )
                .frame(width: 10, height: 10)
                .shadow(color: Color.xuraGold, radius: 4)

            // White ball on the track
            Circle()
                .fill(Color.white)
                .frame(width: 5, height: 5)
                .shadow(color: .white, radius: 4)
                .offset(x: 11, y: -16)
        }
        .frame(width: 54, height: 54)
    }
}

// MARK: - Number guess icon

struct NumberGuessIcon: View {
    var body: some View {
        ZStack {
            // Card body
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: [Color.xuraCyan.opacity(0.28), Color.xuraCyan.opacity(0.07)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .frame(width: 42, height: 52)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.xuraCyan, Color.xuraCyan.opacity(0.35)],
                                startPoint: .top, endPoint: .bottom
                            ),
                            lineWidth: 1.8
                        )
                )
                .shadow(color: Color.xuraCyan.opacity(0.45), radius: 10)

            // "?" glyph with gradient
            Text("?")
                .font(.system(size: 32, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, Color.xuraCyan],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .shadow(color: Color.xuraCyan, radius: 5)

            // Top-right sparkle
            Image(systemName: "sparkle")
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(Color.xuraCyan.opacity(0.9))
                .shadow(color: Color.xuraCyan, radius: 3)
                .offset(x: 17, y: -20)

            // Bottom-left dot
            Circle()
                .fill(Color.xuraCyan.opacity(0.55))
                .frame(width: 4, height: 4)
                .offset(x: -16, y: 19)
        }
    }
}

// MARK: - Color guess icon

struct ColorGuessIcon: View {
    var body: some View {
        ZStack {
            // Left red half + right black half clipped to circle
            HStack(spacing: 0) {
                LinearGradient(
                    colors: [Color(red: 0.88, green: 0.08, blue: 0.08),
                             Color(red: 0.42, green: 0.02, blue: 0.02)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                LinearGradient(
                    colors: [Color(white: 0.22), Color(white: 0.06)],
                    startPoint: .topTrailing, endPoint: .bottomLeading
                )
            }
            .frame(width: 54, height: 54)
            .clipShape(Circle())

            // Pink border + glow
            Circle()
                .strokeBorder(Color.xuraPink.opacity(0.75), lineWidth: 2)
                .frame(width: 54, height: 54)
                .shadow(color: Color.xuraPink.opacity(0.6), radius: 7)

            // Centre divider line with glow
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.xuraPink.opacity(0.2), Color.xuraPink, Color.xuraPink.opacity(0.2)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .frame(width: 2, height: 54)
                .shadow(color: Color.xuraPink, radius: 5)

            // R / B labels
            HStack(spacing: 14) {
                Text("R")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: Color.red.opacity(0.6), radius: 3)
                Text("B")
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundColor(.white.opacity(0.65))
            }
        }
        .frame(width: 54, height: 54)
        .clipShape(Circle())
    }
}

// MARK: - Slot machine icon

struct SlotMachineIcon: View {
    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            // Machine body
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.26, green: 0.08, blue: 0.46),
                                 Color(red: 0.12, green: 0.03, blue: 0.26)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.xuraGold, Color.xuraGold.opacity(0.4)],
                                    startPoint: .top, endPoint: .bottom
                                ),
                                lineWidth: 2
                            )
                    )
                    .shadow(color: Color.purple.opacity(0.65), radius: 8)

                // Three reel windows
                HStack(spacing: 3) {
                    reelWindow("7", .xuraGold)
                    reelWindow("♥", .xuraPink)
                    reelWindow("★", .xuraCyan)
                }
            }
            .frame(width: 50, height: 40)

            // Lever pulled up
            VStack(spacing: 0) {
                Circle()
                    .fill(RadialGradient(
                        colors: [.white, Color.xuraPink],
                        center: .topLeading, startRadius: 0, endRadius: 5
                    ))
                    .frame(width: 8, height: 8)
                    .shadow(color: Color.xuraPink, radius: 4)
                Capsule()
                    .fill(LinearGradient(
                        colors: [Color.xuraGold, Color.xuraGold.opacity(0.5)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .frame(width: 3, height: 20)
                    .shadow(color: Color.xuraGold.opacity(0.4), radius: 2)
            }
            .offset(y: -6)
        }
        .frame(width: 62, height: 44)
    }

    private func reelWindow(_ symbol: String, _ color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.black.opacity(0.75))
                .frame(width: 14, height: 22)
                .overlay(
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(color.opacity(0.45), lineWidth: 0.8)
                )
            Text(symbol)
                .font(.system(size: 12, weight: .black))
                .foregroundColor(color)
                .shadow(color: color, radius: 3)
        }
    }
}

#Preview {
    ZStack {
        Color.xuraBlack.ignoresSafeArea()
        HStack(spacing: 24) {
            RouletteWheelIcon()
            NumberGuessIcon()
            ColorGuessIcon()
            SlotMachineIcon()
        }
    }
}
