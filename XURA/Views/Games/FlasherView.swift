import SwiftUI
import Combine

// European roulette wheel: 37 slots, clockwise from 0 at top
private let wheelSequence = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23,
                              10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
private let redNumbers: Set<Int> = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

struct FlasherView: View {
    @Environment(AppCoordinator.self) private var coordinator

    let betAmount: String

    @State private var rotation: Double = 0
    @State private var isSpinning   = true
    @State private var resultNumber: Int? = nil
    @State private var isWin       = false
    @State private var winAmount   = ""
    @State private var timedOut    = false
    @State private var didNavigate = false
    @State private var secondsLeft = UserPrefs.betTimeout

    private let spinTimer      = Timer.publish(every: 1.0 / 60, on: .main, in: .common).autoconnect()
    private let countdownTimer = Timer.publish(every: 1.0,       on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                Spacer()

                ZStack {
                    wheelCanvas
                        .rotationEffect(.degrees(rotation), anchor: .center)
                        .frame(width: 290, height: 290)

                    // Fixed pointer at top
                    Triangle()
                        .fill(Color.xuraGold)
                        .frame(width: 16, height: 20)
                        .offset(y: -157)

                    if let n = resultNumber {
                        resultBubble(n)
                    }
                }

                Spacer()

                statusSection
            }
        }
        .navigationBarBackButtonHidden(true)
        .onReceive(spinTimer) { _ in
            guard isSpinning else { return }
            rotation += 3.5
        }
        .onReceive(countdownTimer) { _ in
            guard isSpinning && resultNumber == nil else { return }
            if secondsLeft > 0 { secondsLeft -= 1 }
        }
        .task {
            do {
                let event = try await XrplWebSocket.shared.waitForPayment(
                    timeout: TimeInterval(UserPrefs.betTimeout)
                )
                await MainActor.run { processResult(event) }
            } catch is CancellationError {
                // view disappeared — ignore
            } catch {
                await MainActor.run {
                    timedOut = true
                    isSpinning = false
                }
            }
        }
    }

    // MARK: - Subviews

    private var header: some View {
        VStack(spacing: 6) {
            Text(resultNumber != nil ? "RESULT" : "SPINNING")
                .font(.xuraScreenTitle)
                .foregroundColor(.xuraTextPrimary)
                .padding(.top, 24)

            Text("You bet \(betAmount)")
                .font(.xuraMicro)
                .tracking(1.0)
                .foregroundColor(.xuraTextTertiary)

            if isSpinning && resultNumber == nil {
                Text("\(secondsLeft)s")
                    .font(.montserrat(13, weight: .bold))
                    .foregroundColor(secondsLeft <= 5 ? .xuraError : .xuraTextTertiary)
                    .animation(.easeInOut(duration: 0.3), value: secondsLeft)
            }
        }
        .padding(.bottom, 8)
    }

    private var wheelCanvas: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let outerR = min(size.width, size.height) / 2 - 2
            let textR  = outerR * 0.78
            let hubR   = outerR * 0.10
            let count  = wheelSequence.count
            let slice  = (2 * Double.pi) / Double(count)

            for (i, number) in wheelSequence.enumerated() {
                let a0 = Double(i) * slice - .pi / 2
                let a1 = Double(i + 1) * slice - .pi / 2

                var wedge = Path()
                wedge.move(to: center)
                wedge.addArc(center: center, radius: outerR,
                             startAngle: .radians(a0), endAngle: .radians(a1), clockwise: false)
                wedge.closeSubpath()

                let fill: Color = {
                    if number == 0           { return Color(red: 0.05, green: 0.45, blue: 0.15) }
                    if redNumbers.contains(number) { return Color(red: 0.70, green: 0.08, blue: 0.12) }
                    return Color(white: 0.11)
                }()
                ctx.fill(wedge, with: .color(fill))
                ctx.stroke(wedge, with: .color(.black.opacity(0.6)), style: StrokeStyle(lineWidth: 0.4))

                let mid = a0 + slice / 2
                let tp  = CGPoint(x: center.x + textR * cos(mid), y: center.y + textR * sin(mid))
                ctx.drawLayer { layer in
                    layer.translateBy(x: tp.x, y: tp.y)
                    layer.rotate(by: .radians(mid + .pi / 2))
                    layer.draw(
                        Text("\(number)")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Color.white),
                        at: .zero
                    )
                }
            }

            // Outer gold ring
            let ring = Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR,
                                               width: outerR * 2, height: outerR * 2))
            ctx.stroke(ring, with: .color(Color(red: 0.85, green: 0.68, blue: 0.18)),
                       style: StrokeStyle(lineWidth: 3))

            // Center hub
            let hub = Path(ellipseIn: CGRect(x: center.x - hubR, y: center.y - hubR,
                                              width: hubR * 2, height: hubR * 2))
            ctx.fill(hub, with: .color(Color(red: 0.85, green: 0.68, blue: 0.18)))
        }
    }

    @ViewBuilder
    private func resultBubble(_ n: Int) -> some View {
        let color: Color = n == 0 ? .xuraSuccess : (redNumbers.contains(n) ? .xuraPink : .xuraCyan)
        ZStack {
            Circle()
                .fill(Color.xuraBlack.opacity(0.85))
                .frame(width: 80, height: 80)
            Text("\(n)")
                .font(.montserrat(36, weight: .bold))
                .foregroundColor(color)
        }
        .transition(.scale.combined(with: .opacity))
    }

    private var statusSection: some View {
        VStack(spacing: 16) {
            if timedOut {
                Text("NO RESPONSE")
                    .font(.xuraCardTitle)
                    .foregroundColor(.xuraTextTertiary)

                Text("Your bet is safe — check transaction history.")
                    .font(.xuraMicro)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button {
                    coordinator.popToRoot()
                } label: {
                    Text("BACK TO GAMES")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(Color.xuraGold)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .padding(.horizontal, 24)
            } else if resultNumber == nil {
                VStack(spacing: 16) {
                    HStack(spacing: 8) {
                        ProgressView().tint(.xuraCyan)
                        Text("Waiting for result…")
                            .font(.xuraMicro)
                            .foregroundColor(.xuraTextTertiary)
                    }

                    Button { coordinator.popToRoot() } label: {
                        Text("CONTINUE BROWSING")
                            .font(.xuraCardTitle)
                            .foregroundColor(.white)
                            .frame(height: 52)
                            .frame(maxWidth: .infinity)
                            .background(Color.xuraIndigo)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                    .padding(.horizontal, 24)
                }
            } else {
                Text(isWin ? winAmount : "Better luck next time!")
                    .font(.xuraCardTitle)
                    .foregroundColor(isWin ? .xuraGold : .xuraTextTertiary)
            }
        }
        .padding(.bottom, 40)
        .animation(.easeInOut(duration: 0.3), value: timedOut)
        .animation(.easeInOut(duration: 0.3), value: resultNumber != nil)
    }

    // MARK: - Game result parsing

    private func processResult(_ event: [String: Any]) {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased()
        else { return }

        let meta    = event["meta"] as? [String: Any]
        let drops   = (meta?["delivered_amount"] as? String).flatMap(UInt64.init) ?? 0
        let xrpStr  = String(format: "+%.6f XRP", Double(drops) / 1_000_000)

        let parts = text.components(separatedBy: ":")

        var win    = false
        var number = 0

        if text.hasPrefix("RLT:") {
            if parts.count >= 3 {
                if parts[1] == "LOTTO" {
                    win = true; number = 0
                } else {
                    win    = parts[2] == "WIN"
                    number = Int(parts[1]) ?? 0
                }
            }
        } else {
            let cmd = parts[0]
            number  = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
            win     = cmd == "WIN" || cmd == "JKPT" || cmd == "LOTO"
        }

        stopWheel(on: number, win: win, amount: xrpStr)
    }

    private func stopWheel(on number: Int, win: Bool, amount: String) {
        let target = targetAngle(for: number)
        isSpinning    = false
        isWin         = win
        winAmount     = amount

        withAnimation(.easeOut(duration: 2.5)) { rotation = target }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 800_000_000)
            withAnimation(.spring(response: 0.4)) { resultNumber = number }
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !didNavigate else { return }
            didNavigate = true
            if win {
                coordinator.push(.win(message: amount))
            } else {
                coordinator.push(.lost(message: ""))
            }
        }
    }

    private func targetAngle(for number: Int) -> Double {
        guard let idx = wheelSequence.firstIndex(of: number) else { return rotation + 1080 }
        let sliceAngle = 360.0 / Double(wheelSequence.count)
        let targetInCycle = Double(idx) * sliceAngle
        let cycles = ceil((rotation - targetInCycle) / 360.0) + 5
        return targetInCycle + cycles * 360.0
    }
}

// Downward-pointing triangle used as the roulette marker
private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path {
            $0.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            $0.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            $0.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            $0.closeSubpath()
        }
    }
}

#Preview {
    NavigationStack {
        FlasherView(betAmount: "1.500000 XRP")
            .environment(AppCoordinator())
    }
}
