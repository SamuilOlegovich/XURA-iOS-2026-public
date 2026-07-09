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
    @State private var idleSpeed:      Double = 0   // текущая скорость idle-спина (°/frame)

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
            UiSoundPlayer.shared.stopRouletteLoop()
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

    private let decelFactor: Double = 0.982   // speed multiplier per frame
    private let minSpeed:    Double = 0.35    // °/frame — stop decel loop below this

    // TRIAL mode: number is known upfront, spin directly to it
    private func spinTo(_ number: Int) {
        spinTask?.cancel()
        HapticManager.spin()
        UiSoundPlayer.shared.play(.spin)
        UiSoundPlayer.shared.startRouletteLoop()
        let idx  = rouletteWheelOrder.firstIndex(of: number) ?? 0
        let land = Double(idx) * sectorDeg + sectorDeg / 2
        // Starting speed calibrated so natural deceleration covers exactly the target distance
        let laps   = Double(Int.random(in: 5...8))
        let dist   = laps * 360.0 + land
        // Actual travel = (speed0 - minSpeed)/(1-d); solve for speed0:
        let speed0 = dist * (1.0 - decelFactor) + minSpeed

        spinTask = Task { @MainActor in
            do {
                shownResult = nil
                rotation    = 0
                try await Task.sleep(for: .milliseconds(16))
                try await runDecel(speed0: speed0, land: land, number: number)
            } catch {}
        }
    }

    // LIVE mode: крутим на максимальной скорости — без торможения, ждём ответа сервера
    private func startIdleSpin() {
        isIdleSpinning = true
        HapticManager.spin()
        UiSoundPlayer.shared.play(.spin)
        UiSoundPlayer.shared.startRouletteLoop()
        idleSpeed = 24.0   // константная максимальная скорость, деселерации нет

        idleTask = Task { @MainActor in
            do {
                while isIdleSpinning {
                    rotation -= idleSpeed   // постоянная скорость, без decel
                    try await Task.sleep(nanoseconds: 16_666_667)
                }
            } catch {}
        }
    }

    // LIVE mode: ответ пришёл — начинаем тормозить с текущей скорости, без рывка
    private func landFrom(currentRotation current: Double, on number: Int) {
        let idx   = rouletteWheelOrder.firstIndex(of: number) ?? 0
        let land  = Double(idx) * sectorDeg + sectorDeg / 2
        let speed = idleSpeed   // снимаем скорость до отмены task

        // Ближайшая точка посадки к тому месту, куда естественно докатится колесо:
        //   naturalStop = current - speed/(1-d) ≈ current - 1333°
        // Выбираем k так, чтобы targetPos ≤ naturalStop и |targetPos - naturalStop| < 360°
        // → speed0 = needed*(1-d) ≈ speed (<0.5% разница), рывок незаметен
        // Finite series: actual travel = (speed - minSpeed)/(1-d)
        let naturalDist = (speed - minSpeed) / (1.0 - decelFactor)
        let naturalStop = current - naturalDist
        let minK = Int(ceil(-(naturalStop + land) / 360.0))
        var targetPos = -land - Double(minK) * 360.0
        if targetPos > naturalStop { targetPos -= 360.0 }
        let needed = current - targetPos
        let speed0 = needed * (1.0 - decelFactor) + minSpeed

        spinTask = Task { @MainActor in
            do {
                try await runDecel(speed0: speed0, land: land, number: number)
            } catch {}
        }
    }

    // Shared deceleration loop: starts at max speed, decelerates frame-by-frame, snaps to sector
    @MainActor
    private func runDecel(speed0: Double, land: Double, number: Int) async throws {
        UiSoundPlayer.shared.decelerateRouletteLoop()
        var speed = speed0
        while speed > minSpeed {
            rotation -= speed
            speed    *= decelFactor
            try await Task.sleep(nanoseconds: 16_666_667)
        }
        // Snap to nearest valid landing in either direction (overshoot or undershoot < 1°)
        let snapTarget = nearestLanding(from: rotation, land: land)
        let snapDist   = abs(snapTarget - rotation)
        if snapDist > 0.05 {
            let dur = max(0.08, min(0.35, snapDist / 60.0))
            withAnimation(.easeOut(duration: dur)) { rotation = snapTarget }
            try await Task.sleep(for: .milliseconds(Int(dur * 1000) + 50))
        }
        UiSoundPlayer.shared.stopRouletteLoop()
        HapticManager.reelStop()
        UiSoundPlayer.shared.play(.rouletteStop)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { shownResult = number }
        try await Task.sleep(for: .milliseconds(1_600))
        onSpinComplete?(number)
    }

    // Returns the nearest valid landing — shortest snap in either direction (max ≈ half sector)
    private func nearestLanding(from current: Double, land: Double) -> Double {
        let k = (-(current + land) / 360.0).rounded()
        return -land - k * 360.0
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
