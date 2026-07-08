import SwiftUI

// MARK: - ViewModel

@Observable
final class SlotReelViewModel {

    // Published to SwiftUI
    var visualOrder: [Int]          // 7 symbols; index 1 = mid (target stop position)
    var position:    Double = 0     // continuous; Int(position) % 7 = top-slot index
    var highlightMid = false

    private(set) var isSpinning = false
    private var spinTask: Task<Void, Never>?

    // Physics — tuned to give ~1.5 s of visible deceleration
    var     idleSpeed:   Double = 0.28   // cells/frame at 60fps ≈ 16.8 cells/s
    private let decelFactor: Double = 0.955
    private let minSpeed:    Double = 0.005

    init(reelIndex: Int) {
        let orders = [SlotReelStrip.idleLeft, SlotReelStrip.idleCenter, SlotReelStrip.idleRight]
        visualOrder = orders[reelIndex]
    }

    // MARK: - Controls

    @MainActor
    func startSpin() {
        guard !isSpinning else { return }
        isSpinning = true
        spinTask = Task { [weak self] in
            guard let self else { return }
            while self.isSpinning && !Task.isCancelled {
                self.position += self.idleSpeed
                try? await Task.sleep(nanoseconds: 16_666_667)
            }
        }
    }

    // Starts at 3× idle speed, decelerates to idleSpeed over ~1.5 s — slot-machine pull effect
    @MainActor
    func startFast() {
        guard !isSpinning else { return }
        isSpinning = true
        var speed: Double = 0.85
        spinTask = Task { [weak self] in
            guard let self else { return }
            while self.isSpinning && !Task.isCancelled {
                self.position += speed
                if speed > self.idleSpeed {
                    speed = max(self.idleSpeed, speed * 0.988)
                }
                try? await Task.sleep(nanoseconds: 16_666_667)
            }
        }
    }

    // Smooth decel to nearest multiple-of-7 landing. Awaits until reel is fully stopped.
    @MainActor
    func stop(newVisualOrder: [Int]) async {
        isSpinning = false
        spinTask?.cancel()
        spinTask = nil

        visualOrder = newVisualOrder

        // Natural stop = position + (idleSpeed − minSpeed) / (1 − decelFactor)
        let naturalDist = (idleSpeed - minSpeed) / (1.0 - decelFactor)
        let naturalStop = position + naturalDist

        // Nearest multiple of 7 to naturalStop; must be forward from current position
        let k = (naturalStop / 7.0).rounded()
        var target = k * 7.0
        if target <= position { target += 7.0 }

        // Calibrate speed0 so the geometric series sums exactly to `target − position`
        let needed = target - position
        let speed0 = needed * (1.0 - decelFactor) + minSpeed

        var speed = speed0
        while speed > minSpeed {
            position += speed
            speed    *= decelFactor
            try? await Task.sleep(nanoseconds: 16_666_667)
        }

        // Sub-cell snap (overshoot < 0.1 cells → barely visible)
        position = (position / 7.0).rounded() * 7.0
    }

    // Instant stop — for timeout / onResume recovery
    @MainActor
    func snapStop(newVisualOrder: [Int]) {
        isSpinning = false
        spinTask?.cancel()
        spinTask = nil
        visualOrder = newVisualOrder
        position = (position / 7.0).rounded() * 7.0
    }

    @MainActor
    func cancelSpin() {
        isSpinning = false
        spinTask?.cancel()
        spinTask = nil
    }

    @MainActor
    func setHighlightMiddle(_ on: Bool) {
        withAnimation(.easeInOut(duration: 0.3)) { highlightMid = on }
    }
}

// MARK: - View

struct SlotReelView: View {
    let vm: SlotReelViewModel
    var reelW: CGFloat = 90

    private let cellH: CGFloat = 88
    private let bg = Color(red: 0.06, green: 0.03, blue: 0.12)

    var body: some View {
        // TimelineView forces a re-render at every display frame (vsync-locked),
        // giving frame-perfect smoothness regardless of @Observable update timing.
        TimelineView(.animation) { _ in
            ZStack {
                bg
                cellsLayer
                fadeOverlay
                if vm.highlightMid { midHighlight }
                dividers
            }
            .frame(width: reelW, height: cellH * 3)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(borderOverlay)
            .shadow(
                color: vm.highlightMid ? Color.xuraGold.opacity(0.32) : .clear,
                radius: 16
            )
            .animation(.easeInOut(duration: 0.3), value: vm.highlightMid)
        }
        .onDisappear { vm.cancelSpin() }
    }

    // MARK: - Cells

    private var cellsLayer: some View {
        let topIdx = Int(vm.position) % 7
        let frac   = vm.position - Double(Int(vm.position))
        let visibleCentre = cellH * 1.5   // y-centre of the 3-row visible area

        return ZStack(alignment: .topLeading) {
            ForEach(-1...3, id: \.self) { slot in
                let vi  = ((topIdx + slot) % 7 + 7) % 7
                let sym = SlotSymbol(rawValue: vm.visualOrder[vi]) ?? .xrp
                let y   = CGFloat(slot) * cellH - CGFloat(frac) * cellH
                let isMid = slot == 1

                // Distance-based size/opacity: 1.0 when centred, 0.0 at ±1 cell away
                let cellCentre = y + cellH * 0.5
                let dist = abs(cellCentre - visibleCentre)
                let t    = max(0.0, 1.0 - Double(dist / cellH))

                ZStack {
                    if vm.highlightMid {
                        // WIN: all cells visible; mid gets label + glow; top/bot at 0.60 opacity
                        VStack(spacing: 3) {
                            Image(systemName: sym.icon)
                                .font(.system(size: isMid ? 30 : 22, weight: .bold))
                                .foregroundStyle(sym.color)
                                .shadow(color: isMid ? sym.color.opacity(0.9) : .clear, radius: 10)
                            if isMid {
                                Text(sym.label)
                                    .font(.montserrat(8, weight: .bold))
                                    .tracking(0.7)
                                    .foregroundStyle(sym.color.opacity(0.80))
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .opacity(isMid ? 1.0 : 0.60)
                    } else {
                        // Spinning / decelerating / stopped (no highlight):
                        // smoothly scale icon size and opacity toward whichever cell is centred
                        Image(systemName: sym.icon)
                            .font(.system(size: CGFloat(16.0 + t * 14.0), weight: .bold))
                            .foregroundStyle(sym.color.opacity(0.25 + t * 0.75))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .frame(width: reelW, height: cellH)
                .offset(y: y)
            }
        }
        .frame(width: reelW, height: cellH * 3, alignment: .topLeading)
        .clipped()
    }

    // MARK: - Overlays

    // Top and bottom fades give the "drum depth" illusion
    private var fadeOverlay: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [bg, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: cellH * 0.58)
            Spacer()
            LinearGradient(colors: [.clear, bg], startPoint: .top, endPoint: .bottom)
                .frame(height: cellH * 0.58)
        }
        .frame(height: cellH * 3)
        .allowsHitTesting(false)
    }

    // Gold wash behind the winning middle cell
    private var midHighlight: some View {
        Color.xuraGold.opacity(0.07)
            .frame(width: reelW, height: cellH)
            .allowsHitTesting(false)
    }

    // Thin horizontal lines separating the three visible cells
    private var dividers: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: cellH)
            Color.xuraGlassBorder.opacity(0.45).frame(height: 0.5)
            Spacer().frame(height: cellH - 0.5)
            Color.xuraGlassBorder.opacity(0.45).frame(height: 0.5)
            Spacer()
        }
        .frame(height: cellH * 3)
        .allowsHitTesting(false)
    }

    private var borderOverlay: some View {
        RoundedRectangle(cornerRadius: 14)
            .strokeBorder(
                vm.highlightMid ? Color.xuraGold.opacity(0.65) : Color.xuraGlassBorder,
                lineWidth: vm.highlightMid ? 1.5 : 1
            )
    }
}

// MARK: - Decorative reel (TimelineView — frame-perfect, no Task loop)

/// Purely visual spinning reel for the bet screen.
/// Uses TimelineView (frame-perfect) + @State startDate (survives parent re-renders).
/// Icon size and opacity scale smoothly based on distance from the visible centre,
/// so the brightest/largest symbol is always the one physically in the middle.
struct DecorativeSlotReelView: View {
    let reelIndex:   Int
    let speed:       Double   // cells per second
    let startOffset: Double   // initial phase in the 7-cell cycle
    var reelW:       CGFloat  = 90

    private let cellH: CGFloat = 88
    private let bg = Color(red: 0.06, green: 0.03, blue: 0.12)

    // @State so this Date is initialised once and survives every parent re-render
    @State private var startDate: Date = Date()

    private var visualOrder: [Int] {
        switch reelIndex {
        case 0:  return SlotReelStrip.idleLeft
        case 1:  return SlotReelStrip.idleCenter
        default: return SlotReelStrip.idleRight
        }
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            let pos = position(at: ctx.date)
            ZStack {
                bg
                cellsLayer(pos: pos)
                fadeOverlay
                dividers
            }
            .frame(width: reelW, height: cellH * 3)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(Color.xuraGlassBorder, lineWidth: 1)
            )
        }
    }

    private func position(at date: Date) -> Double {
        let raw = speed * date.timeIntervalSince(startDate) + startOffset
        return raw.truncatingRemainder(dividingBy: 7.0)
    }

    private func cellsLayer(pos: Double) -> some View {
        let topIdx = Int(pos) % 7
        let frac   = pos - Double(Int(pos))
        let visibleCentre = cellH * 1.5   // y-coordinate of the visible midpoint

        return ZStack(alignment: .topLeading) {
            ForEach(-1...3, id: \.self) { slot in
                let vi  = ((topIdx + slot) % 7 + 7) % 7
                let sym = SlotSymbol(rawValue: visualOrder[vi]) ?? .xrp
                let y   = CGFloat(slot) * cellH - CGFloat(frac) * cellH

                // Proximity to the visible centre: 1.0 = exactly centred, 0.0 = ≥1 cell away
                let cellCentre = y + cellH * 0.5
                let dist = abs(cellCentre - visibleCentre)
                let t    = max(0.0, 1.0 - Double(dist / cellH))

                let alpha    = 0.25 + t * 0.75          // 0.25 … 1.0
                let iconSize = CGFloat(16.0 + t * 14.0) // 16 … 30 pt

                Image(systemName: sym.icon)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(sym.color.opacity(alpha))
                    .frame(width: reelW, height: cellH)
                    .offset(y: y)
            }
        }
        .frame(width: reelW, height: cellH * 3, alignment: .topLeading)
        .clipped()
    }

    private var fadeOverlay: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [bg, .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: cellH * 0.58)
            Spacer()
            LinearGradient(colors: [.clear, bg], startPoint: .top, endPoint: .bottom)
                .frame(height: cellH * 0.58)
        }
        .frame(height: cellH * 3)
        .allowsHitTesting(false)
    }

    private var dividers: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: cellH)
            Color.xuraGlassBorder.opacity(0.45).frame(height: 0.5)
            Spacer().frame(height: cellH - 0.5)
            Color.xuraGlassBorder.opacity(0.45).frame(height: 0.5)
            Spacer()
        }
        .frame(height: cellH * 3)
        .allowsHitTesting(false)
    }
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        @State private var left   = SlotReelViewModel(reelIndex: 0)
        @State private var center = SlotReelViewModel(reelIndex: 1)
        @State private var right  = SlotReelViewModel(reelIndex: 2)
        @State private var stopped = false

        var body: some View {
            ZStack {
                Color(red: 0.04, green: 0.02, blue: 0.08).ignoresSafeArea()

                VStack(spacing: 32) {
                    HStack(spacing: 8) {
                        SlotReelView(vm: left)
                        SlotReelView(vm: center)
                        SlotReelView(vm: right)
                    }
                    .onAppear {
                        left.startSpin()
                        center.startSpin()
                        right.startSpin()
                    }

                    Button(stopped ? "SPIN" : "STOP") {
                        if stopped {
                            stopped = false
                            Task { @MainActor in
                                left.startSpin()
                                center.startSpin()
                                right.startSpin()
                            }
                        } else {
                            stopped = true
                            Task { @MainActor in
                                let order0 = SlotReelStrip.buildVisualOrder(top: 5, mid: 0, bot: 2)
                                let order1 = SlotReelStrip.buildVisualOrder(top: 3, mid: 0, bot: 1)
                                let order2 = SlotReelStrip.buildVisualOrder(top: 1, mid: 0, bot: 4)
                                await left.stop(newVisualOrder: order0)
                                try? await Task.sleep(for: .milliseconds(400))
                                await center.stop(newVisualOrder: order1)
                                try? await Task.sleep(for: .milliseconds(400))
                                await right.stop(newVisualOrder: order2)
                                try? await Task.sleep(for: .milliseconds(200))
                                left.setHighlightMiddle(true)
                                center.setHighlightMiddle(true)
                                right.setHighlightMiddle(true)
                            }
                        }
                    }
                    .font(.montserrat(14, weight: .bold))
                    .foregroundStyle(Color.xuraGold)
                    .padding(.horizontal, 32)
                    .frame(height: 52)
                    .background(Color.xuraGold.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }
    return PreviewWrapper()
}
