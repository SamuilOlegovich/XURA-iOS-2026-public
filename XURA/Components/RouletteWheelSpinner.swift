import SwiftUI

// European roulette wheel order clockwise from 0 at top
let rouletteWheelOrder: [Int] = [
    0, 32, 15, 19,  4, 21,  2, 25, 17, 34,  6, 27, 13,
    36, 11, 30,  8, 23, 10,  5, 24, 16, 33,  1, 20, 14,
    31,  9, 22, 18, 29,  7, 28, 12, 35,  3, 26
]
let rouletteRedNums: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

func rouletteNumColor(_ n: Int) -> Color {
    if n == 0 { return Color(red: 0.10, green: 0.90, blue: 0.30) }
    return rouletteRedNums.contains(n)
        ? Color(red: 0.85, green: 0.12, blue: 0.16)
        : .white
}

// MARK: - Spinning wheel

struct RouletteWheelSpinner: View {
    let targetNumber: Int
    var onSpinComplete: ((Int) -> Void)? = nil

    @State private var rotation:    Double = 0
    @State private var shownResult: Int?   = nil

    private let sectorDeg: Double = 360.0 / 37.0

    var body: some View {
        GeometryReader { geo in
            wheelContent(in: geo)
        }
        .onAppear { spinTo(targetNumber) }
    }

    @ViewBuilder
    private func wheelContent(in geo: GeometryProxy) -> some View {
        let diam   = min(geo.size.width, geo.size.height)
        let r      = max(diam / 2, 1)
        let rOuter = r * 0.934
        let rInner = r * 0.386
        let rNum   = r * 0.762
        let ringW  = r * 0.057

        ZStack {
            // ── Spinning disc ─────────────────────────────────────────
            ZStack {
                // Sectors
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    for (i, n) in rouletteWheelOrder.enumerated() {
                        let s = Double(i) * sectorDeg - 90
                        let e = s + sectorDeg

                        var path = Path()
                        path.addArc(center: c, radius: rOuter,
                                    startAngle: .degrees(s), endAngle: .degrees(e),
                                    clockwise: false)
                        path.addArc(center: c, radius: rInner,
                                    startAngle: .degrees(e), endAngle: .degrees(s),
                                    clockwise: true)
                        path.closeSubpath()

                        let fill: Color
                        if n == 0 {
                            fill = Color(red: 0.04, green: 0.44, blue: 0.16)
                        } else if rouletteRedNums.contains(n) {
                            fill = Color(red: 0.76, green: 0.07, blue: 0.12)
                        } else {
                            fill = Color(red: 0.09, green: 0.04, blue: 0.04)
                        }
                        ctx.fill(path, with: .color(fill))

                        // Divider line between sectors
                        let sRad = s * .pi / 180
                        var line = Path()
                        line.move(to:    CGPoint(x: c.x + cos(sRad) * rInner,
                                                 y: c.y + sin(sRad) * rInner))
                        line.addLine(to: CGPoint(x: c.x + cos(sRad) * rOuter,
                                                 y: c.y + sin(sRad) * rOuter))
                        ctx.stroke(line, with: .color(.black.opacity(0.55)), lineWidth: 0.7)
                    }
                }
                .frame(width: diam, height: diam)

                // Numbers
                ForEach(0..<37, id: \.self) { i in
                    let mid = Double(i) * sectorDeg + sectorDeg / 2 - 90
                    let rad = mid * .pi / 180
                    Text("\(rouletteWheelOrder[i])")
                        .font(.system(size: r * 0.108, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.28))
                        .rotationEffect(.degrees(mid + 90))
                        .position(x: r + cos(rad) * rNum,
                                  y: r + sin(rad) * rNum)
                }

                // Donut hole cover
                Circle()
                    .fill(Color(red: 0.05, green: 0.03, blue: 0.08))
                    .frame(width: rInner * 2 - 2, height: rInner * 2 - 2)
            }
            .rotationEffect(.degrees(rotation))
            .frame(width: diam, height: diam)

            // ── Static elements ───────────────────────────────────────

            // Outer gold ring
            Circle()
                .strokeBorder(
                    AngularGradient(gradient: Gradient(stops: [
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.00),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.25),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.50),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.75),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 1.00),
                    ]), center: .center),
                    lineWidth: ringW
                )
                .frame(width: diam, height: diam)

            // Inner rim accent line
            Circle()
                .strokeBorder(
                    Color(red: 0.62, green: 0.42, blue: 0.08).opacity(0.55),
                    lineWidth: 1.2
                )
                .frame(width: rInner * 2 + 2, height: rInner * 2 + 2)

            // Result number in center (appears after spin)
            if let n = shownResult {
                Text("\(n)")
                    .font(.system(size: r * 0.46, weight: .black, design: .rounded))
                    .foregroundColor(rouletteNumColor(n))
                    .shadow(color: rouletteNumColor(n).opacity(0.85), radius: 12)
                    .transition(.scale(scale: 0.15).combined(with: .opacity))
            }

            // Pointer triangle (tip points DOWN into wheel)
            RoulettePointerShape()
                .fill(Color(red: 0.08, green: 0.90, blue: 0.28))
                .shadow(color: Color.green.opacity(0.8), radius: 6)
                .frame(width: r * 0.066, height: r * 0.094)
                .offset(y: -(rOuter + ringW * 0.45 + 1))
        }
        .frame(width: diam, height: diam)
        .position(x: geo.size.width / 2, y: geo.size.height / 2)
    }

    // MARK: - Spin logic

    private func spinTo(_ number: Int) {
        shownResult = nil
        rotation    = 0

        let idx    = rouletteWheelOrder.firstIndex(of: number) ?? 0
        let land   = Double(idx) * sectorDeg + sectorDeg / 2
        let spins  = Double(Int.random(in: 7...10))
        let target = -(spins * 360 + land)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
            withAnimation(.easeOut(duration: 5.0)) {
                rotation = target
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 5.4) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                shownResult = number
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 7.0) {
            onSpinComplete?(number)
        }
    }
}

// MARK: - Triangle pointer shape

private struct RoulettePointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.midX, y: rect.maxY))  // tip (points down)
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        RouletteWheelSpinner(targetNumber: 17)
            .padding(32)
    }
}
