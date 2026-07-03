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
    // nil = idle spin (LIVE mode: waiting for server result)
    // non-nil = spin to this exact number (TRIAL mode, or when server result arrives)
    var targetNumber: Int?
    var onSpinComplete: ((Int) -> Void)? = nil

    @State private var rotation:       Double = 0
    @State private var shownResult:    Int?   = nil
    @State private var spinTask:       Task<Void, Never>? = nil
    @State private var idleTask:       Task<Void, Never>? = nil
    @State private var isIdleSpinning: Bool   = false

    private let sectorDeg: Double = 360.0 / 37.0

    private var centerColor: Color {
        guard let n = shownResult else { return Color(red: 0.05, green: 0.03, blue: 0.08) }
        if n == 0 { return Color(red: 0.04, green: 0.44, blue: 0.16) }
        return rouletteRedNums.contains(n)
            ? Color(red: 0.76, green: 0.07, blue: 0.12)
            : Color(red: 0.09, green: 0.04, blue: 0.04)
    }

    var body: some View {
        GeometryReader { geo in
            wheelContent(in: geo)
        }
        .onAppear {
            if let n = targetNumber {
                spinTo(n)           // TRIAL: number known upfront
            } else {
                startIdleSpin()     // LIVE: spin until server responds
            }
        }
        .onChange(of: targetNumber) { _, n in
            guard let n, isIdleSpinning else { return }
            isIdleSpinning = false
            idleTask?.cancel()
            landFrom(currentRotation: rotation, on: n)
        }
        .onDisappear {
            isIdleSpinning = false
            idleTask?.cancel()
            spinTask?.cancel()
        }
    }

    @ViewBuilder
    private func wheelContent(in geo: GeometryProxy) -> some View {
        let diam    = min(geo.size.width, geo.size.height)
        let r       = max(diam / 2, 1)
        let rOuter  = r * 0.934
        let rInner  = r * 0.386
        let rMid    = r * 0.730
        let rNum    = r * 0.855
        let ringW   = r * 0.057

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
                        .font(.system(size: r * 0.082, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.28))
                        .rotationEffect(.degrees(mid + 90))
                        .position(x: r + cos(rad) * rNum,
                                  y: r + sin(rad) * rNum)
                }

                // Donut hole cover
                Circle()
                    .fill(centerColor)
                    .animation(.easeInOut(duration: 0.5), value: shownResult)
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

            // Middle gold ring
            Circle()
                .strokeBorder(
                    AngularGradient(gradient: Gradient(stops: [
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.00),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.25),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.50),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.75),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 1.00),
                    ]), center: .center),
                    lineWidth: r * 0.026
                )
                .frame(width: rMid * 2, height: rMid * 2)

            // Inner center ring
            Circle()
                .strokeBorder(
                    AngularGradient(gradient: Gradient(stops: [
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.00),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.25),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 0.50),
                        .init(color: Color(red: 0.58, green: 0.34, blue: 0.06), location: 0.75),
                        .init(color: Color(red: 1.00, green: 0.80, blue: 0.24), location: 1.00),
                    ]), center: .center),
                    lineWidth: r * 0.022
                )
                .frame(width: rInner * 2 + r * 0.022, height: rInner * 2 + r * 0.022)

            // Result number in center
            if let n = shownResult {
                Text("\(n)")
                    .font(.system(size: r * 0.46, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 1.0, green: 0.84, blue: 0.28))
                    .shadow(color: Color(red: 1.0, green: 0.84, blue: 0.28).opacity(0.85), radius: 12)
                    .transition(.scale(scale: 0.15).combined(with: .opacity))
            }

            // Pointer triangle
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

    // TRIAL mode: number is known upfront, spin directly to it
    private func spinTo(_ number: Int) {
        spinTask?.cancel()
        let idx    = rouletteWheelOrder.firstIndex(of: number) ?? 0
        let land   = Double(idx) * sectorDeg + sectorDeg / 2
        let spins  = Double(Int.random(in: 7...10))
        let target = -(spins * 360 + land)

        spinTask = Task { @MainActor in
            do {
                shownResult = nil
                rotation    = 0
                try await Task.sleep(for: .milliseconds(60))
                withAnimation(.easeOut(duration: 5.0)) { rotation = target }
                try await Task.sleep(for: .milliseconds(5_340))
                withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                    shownResult = number
                }
                try await Task.sleep(for: .milliseconds(1_600))
                onSpinComplete?(number)
            } catch {
                // cancelled — view disappeared or Skip was pressed
            }
        }
    }

    // LIVE mode: spin continuously at idle speed until number arrives
    private func startIdleSpin() {
        isIdleSpinning = true
        idleTask = Task { @MainActor in
            do {
                while true {
                    try await Task.sleep(nanoseconds: 16_666_667)  // ~60 fps
                    rotation -= 3.5
                }
            } catch {
                // Task cancelled — number arrived or view disappeared
            }
        }
    }

    // LIVE mode: server result arrived — decelerate from current rotation and land on number
    private func landFrom(currentRotation current: Double, on number: Int) {
        let idx      = rouletteWheelOrder.firstIndex(of: number) ?? 0
        let land     = Double(idx) * sectorDeg + sectorDeg / 2
        // current is negative (e.g. -1234°). Compute target so wheel does 5-7 more full rotations
        // and ends with sector[idx] under the pointer.
        let fullDone = floor(-current / 360.0)
        let extra    = Double(Int.random(in: 5...7))
        let target   = -((fullDone + extra + 1) * 360.0 + land)

        spinTask = Task { @MainActor in
            do {
                withAnimation(.easeOut(duration: 5.0)) { rotation = target }
                try await Task.sleep(for: .milliseconds(5_340))
                withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                    shownResult = number
                }
                try await Task.sleep(for: .milliseconds(1_600))
                onSpinComplete?(number)
            } catch {
                // cancelled — Skip was pressed after number arrived
            }
        }
    }
}

// MARK: - Triangle pointer shape

private struct RoulettePointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to:    CGPoint(x: rect.midX, y: rect.maxY))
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
