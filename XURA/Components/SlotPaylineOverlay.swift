import SwiftUI

// Transparent Canvas overlay drawn on top of the 3×3 reel grid.
// Reveals each winning payline sequentially: cell borders glow → line traces → badge appears.
// Icons are NOT covered: the line is thin (2 pt core) and cells are highlighted via border, not fill.
// Wins must arrive pre-sorted from least valuable to most valuable symbol.

struct SlotPaylineOverlay: View {
    let wins:    [(payline: SlotPayline, symbol: Int)]
    let reelGap: CGFloat   // gap between reels, e.g. 8

    @State private var startDate: Date? = nil

    // Timing per line
    private let revealDuration: Double = 0.55   // time to trace the full line
    private let holdDuration:   Double = 0.30   // pause before next line starts
    private var slotDuration:   Double { revealDuration + holdDuration }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                guard let start = startDate,
                      !wins.isEmpty,
                      size.width > 0, size.height > 0 else { return }

                let elapsed = tl.date.timeIntervalSince(start)
                let cellW   = (size.width - reelGap * 2) / 3
                let cellH   = size.height / 3

                for (i, win) in wins.enumerated() {
                    let lineStart   = Double(i) * slotDuration
                    let rawProgress = (elapsed - lineStart) / revealDuration
                    guard rawProgress > 0 else { break }
                    let progress = easeOut(min(1.0, rawProgress))
                    drawWin(ctx: &ctx, win: win, progress: progress, cW: cellW, cH: cellH)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
        // .task(id:) fires on first appear AND on every wins change — replaces onAppear+onChange
        .task(id: wins.map { $0.payline.rawValue }) {
            startDate = wins.isEmpty ? nil : Date()
        }
    }

    // MARK: - Draw one winning line

    private func drawWin(ctx: inout GraphicsContext,
                         win: (payline: SlotPayline, symbol: Int),
                         progress: Double,
                         cW: CGFloat, cH: CGFloat) {
        let color = win.payline.color
        let cells = win.payline.cells
        let pts   = cells.map { cellCenter(row: $0.row, col: $0.col, cW: cW, cH: cH) }

        // 1. ── Cell border highlight ───────────────────────────────────────────
        // Cells fade in sequentially as the trace passes through them.
        // Drawn as a BORDER (not fill) so icons stay fully visible.
        for (j, cell) in cells.enumerated() {
            let cellT = max(0.0, min(1.0, progress * 3.0 - Double(j)))
            guard cellT > 0 else { continue }
            let rect   = cellRect(row: cell.row, col: cell.col, cW: cW, cH: cH)
            let inner  = rect.insetBy(dx: 4, dy: 4)
            let border = Path(roundedRect: inner, cornerRadius: 10)
            // Very subtle tint so icon colour still shows through
            ctx.fill(border, with: .color(color.opacity(0.08 * cellT)))
            // Bright border ring — primary visual indicator for the winning cell
            ctx.stroke(border, with: .color(color.opacity(0.85 * cellT)),
                       style: .init(lineWidth: 2.0))
            // Outer soft glow ring
            let outer = Path(roundedRect: inner.insetBy(dx: -4, dy: -4), cornerRadius: 14)
            ctx.stroke(outer, with: .color(color.opacity(0.18 * cellT)),
                       style: .init(lineWidth: 5))
        }

        // 2. ── Traced line ──────────────────────────────────────────────────────
        // Three layers: wide outer glow (subtle), narrow glow, hair-thin core.
        // Total visible width stays narrow so icons are not obscured.
        let L1    = dist(pts[0], pts[1])
        let L2    = dist(pts[1], pts[2])
        let total = L1 + L2
        let drawn = progress * total
        let path  = partialPath(pts: pts, L1: L1, L2: L2, drawn: drawn)

        // Outer soft glow — barely visible, just adds depth
        ctx.stroke(path, with: .color(color.opacity(0.14)),
                   style: .init(lineWidth: 12, lineCap: .round, lineJoin: .round))
        // Inner glow
        ctx.stroke(path, with: .color(color.opacity(0.45)),
                   style: .init(lineWidth: 4, lineCap: .round, lineJoin: .round))
        // Core — thin, sharp line
        ctx.stroke(path, with: .color(color),
                   style: .init(lineWidth: 2, lineCap: .round, lineJoin: .round))

        // 3. ── Node dots at each waypoint ─────────────────────────────────────
        let thresholds: [Double] = [0, L1, L1 + L2]
        for (j, pt) in pts.enumerated() {
            let delta = drawn - thresholds[j]
            guard delta > 0 else { continue }
            let scale  = min(1.0, delta / 12.0)
            let r      = CGFloat(5.0 * scale)
            let dotBox = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
            ctx.fill(Path(ellipseIn: dotBox), with: .color(color.opacity(scale)))
            ctx.stroke(Path(ellipseIn: dotBox), with: .color(.white.opacity(0.70 * scale)),
                       style: .init(lineWidth: 1.0))
        }

        // 4. ── Badge pill ──────────────────────────────────────────────────────
        // Appears after 70% of the trace is complete.
        guard progress >= 0.70 else { return }
        let alpha  = min(1.0, (progress - 0.70) / 0.30)
        let sym    = SlotSymbol(rawValue: win.symbol) ?? .xrp
        let label  = "\(sym.label) ×\(sym.multiplier)"
        let offset = win.payline.badgeOffset
        let midPt  = pts[1]
        let center = CGPoint(
            x: midPt.x + offset.width  * cW,
            y: midPt.y + offset.height * cH
        )
        let badgeW = CGFloat(label.count) * 7.6 + 18
        let badgeH: CGFloat = 20
        let pill = Path(roundedRect: CGRect(x: center.x - badgeW / 2,
                                            y: center.y - badgeH / 2,
                                            width: badgeW, height: badgeH),
                        cornerRadius: 10)
        let dark = Color(red: 0.04, green: 0.02, blue: 0.08)
        ctx.fill(pill,   with: .color(dark.opacity(0.93 * alpha)))
        ctx.stroke(pill, with: .color(color.opacity(alpha)),
                   style: .init(lineWidth: 1.2))
        let txt = ctx.resolve(
            Text(label)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(color.opacity(alpha))
        )
        ctx.draw(txt, at: center)
    }

    // MARK: - Geometry helpers

    private func cellRect(row: Int, col: Int, cW: CGFloat, cH: CGFloat) -> CGRect {
        CGRect(x: CGFloat(col) * (cW + reelGap),
               y: CGFloat(row) * cH,
               width: cW, height: cH)
    }

    private func cellCenter(row: Int, col: Int, cW: CGFloat, cH: CGFloat) -> CGPoint {
        let r = cellRect(row: row, col: col, cW: cW, cH: cH)
        return CGPoint(x: r.midX, y: r.midY)
    }

    private func partialPath(pts: [CGPoint], L1: Double, L2: Double, drawn: Double) -> Path {
        var path = Path()
        path.move(to: pts[0])
        if drawn <= L1 {
            let t = L1 > 0 ? drawn / L1 : 0
            path.addLine(to: lerp(pts[0], pts[1], t))
        } else {
            path.addLine(to: pts[1])
            let t = L2 > 0 ? (drawn - L1) / L2 : 0
            path.addLine(to: lerp(pts[1], pts[2], t))
        }
        return path
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> Double {
        let dx = b.x - a.x, dy = b.y - a.y
        return sqrt(dx * dx + dy * dy)
    }

    private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    private func easeOut(_ t: Double) -> Double {
        1 - pow(1 - max(0.0, min(1.0, t)), 3)
    }
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        private let reelGap: CGFloat = 8

        private let wins: [(payline: SlotPayline, symbol: Int)] = [
            (payline: .top,      symbol: SlotSymbol.rocket.rawValue),
            (payline: .diagDown, symbol: SlotSymbol.diamond.rawValue),
            (payline: .middle,   symbol: SlotSymbol.moon.rawValue),
        ]

        var body: some View {
            ZStack {
                Color(red: 0.04, green: 0.02, blue: 0.08).ignoresSafeArea()

                GeometryReader { geo in
                    let cw = (geo.size.width - reelGap * 2) / 3
                    let ch: CGFloat = 88
                    ZStack {
                        HStack(spacing: reelGap) {
                            ForEach(0..<3, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color(red: 0.06, green: 0.03, blue: 0.12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                                    )
                                    .frame(width: cw, height: ch * 3)
                            }
                        }
                        SlotPaylineOverlay(wins: wins, reelGap: reelGap)
                            .frame(width: geo.size.width, height: ch * 3)
                    }
                    .frame(width: geo.size.width, height: ch * 3)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
                .padding(.horizontal, 24)
            }
        }
    }
    return PreviewWrapper()
}
