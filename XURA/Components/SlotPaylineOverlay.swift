import SwiftUI

// Transparent Canvas overlay drawn on top of the 3×3 reel grid.
// Animates each winning payline sequentially: trace → dots → badge.

struct SlotPaylineOverlay: View {
    let wins:     [(payline: SlotPayline, symbol: Int)]
    let cellSize: CGSize    // single cell, e.g. (90, 88)
    let reelGap:  CGFloat   // horizontal gap between reels, e.g. 8

    @State private var startDate: Date? = nil

    // Per-spec timing
    private let drawDuration:   Double = 0.580   // seconds per line
    private let betweenDelay:   Double = 0.640   // seconds between lines
    private let badgeThreshold: Double = 0.72    // progress when badge fades in

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, _ in
                guard let start = startDate, !wins.isEmpty else { return }
                let elapsed = tl.date.timeIntervalSince(start)

                for (i, win) in wins.enumerated() {
                    let lineStart   = Double(i) * (drawDuration + betweenDelay)
                    let lineElapsed = elapsed - lineStart
                    guard lineElapsed > 0 else { break }   // lines start sequentially
                    let raw      = min(1.0, lineElapsed / drawDuration)
                    let progress = easeInOut(raw)
                    drawWin(ctx: &ctx, win: win, progress: progress)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !wins.isEmpty else { return }
            startDate = Date()
        }
        .onDisappear { startDate = nil }
        .onChange(of: wins.map(\.payline.rawValue)) {
            // Restart animation if the win set changes mid-session
            startDate = wins.isEmpty ? nil : Date()
        }
    }

    // MARK: - Draw one winning line

    private func drawWin(ctx: inout GraphicsContext,
                         win: (payline: SlotPayline, symbol: Int),
                         progress: Double) {
        let color = win.payline.color
        let pts   = win.payline.cells.map { cellCenter(row: $0.row, col: $0.col) }

        let L1    = dist(pts[0], pts[1])
        let L2    = dist(pts[1], pts[2])
        let total = L1 + L2
        let drawn = progress * total

        // 1. Traced path (glow + solid line)
        let traced = partialPath(pts: pts, L1: L1, L2: L2, drawn: drawn)
        let glowW  = cellSize.height * 0.24
        let lineW  = cellSize.height * 0.055
        ctx.stroke(traced, with: .color(color.opacity(0.19)), style: .init(lineWidth: glowW, lineCap: .round, lineJoin: .round))
        ctx.stroke(traced, with: .color(color),               style: .init(lineWidth: lineW, lineCap: .round, lineJoin: .round))

        // 2. Dots at each node — pop in as trace reaches them
        drawNode(ctx: &ctx, at: pts[0], color: color, drawn: drawn, threshold: 0)
        drawNode(ctx: &ctx, at: pts[1], color: color, drawn: drawn, threshold: L1)
        drawNode(ctx: &ctx, at: pts[2], color: color, drawn: drawn, threshold: L1 + L2)

        // 3. Badge (fades in during last 28% of animation)
        guard progress >= badgeThreshold else { return }
        let alpha = (progress - badgeThreshold) / (1.0 - badgeThreshold)
        drawBadge(ctx: &ctx, win: win, midPt: pts[1], color: color, alpha: alpha)
    }

    // MARK: - Node dot

    private func drawNode(ctx: inout GraphicsContext, at pt: CGPoint,
                          color: Color, drawn: Double, threshold: Double) {
        let delta = drawn - threshold
        guard delta > 0 else { return }
        let scale = min(1.0, delta / 14.0)   // pop in over 14pt of trace
        let r     = 10.0 * scale
        let rect  = CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)
        ctx.fill(Path(ellipseIn: rect.insetBy(dx: -5, dy: -5)), with: .color(color.opacity(0.18 * scale)))
        ctx.fill(Path(ellipseIn: rect),                          with: .color(color.opacity(0.65 * scale)))
        ctx.stroke(Path(ellipseIn: rect), with: .color(color.opacity(scale)),
                   style: .init(lineWidth: 1.5))
    }

    // MARK: - Badge pill

    private func drawBadge(ctx: inout GraphicsContext,
                           win: (payline: SlotPayline, symbol: Int),
                           midPt: CGPoint, color: Color, alpha: Double) {
        let sym    = SlotSymbol(rawValue: win.symbol) ?? .xrp
        let label  = "\(sym.label) ×\(sym.multiplier)"
        let offset = win.payline.badgeOffset
        let center = CGPoint(
            x: midPt.x + offset.width  * cellSize.width,
            y: midPt.y + offset.height * cellSize.height
        )

        let badgeW = CGFloat(label.count) * 7.2 + 14
        let badgeH: CGFloat = 18
        let pill   = Path(roundedRect: CGRect(x: center.x - badgeW / 2,
                                              y: center.y - badgeH / 2,
                                              width: badgeW, height: badgeH),
                          cornerRadius: 9)
        let bg = Color(red: 0.04, green: 0.02, blue: 0.08)
        ctx.fill(pill,   with: .color(bg.opacity(0.86 * alpha)))
        ctx.stroke(pill, with: .color(color.opacity(0.90 * alpha)), style: .init(lineWidth: 1))

        let txt = ctx.resolve(
            Text(label)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(color.opacity(alpha))
        )
        ctx.draw(txt, at: center)
    }

    // MARK: - Geometry helpers

    private func cellCenter(row: Int, col: Int) -> CGPoint {
        CGPoint(
            x: CGFloat(col) * (cellSize.width + reelGap) + cellSize.width  / 2,
            y: CGFloat(row) *  cellSize.height            + cellSize.height / 2
        )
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

    private func easeInOut(_ t: Double) -> Double {
        t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
    }
}

// MARK: - Preview

#Preview {
    struct PreviewWrapper: View {
        private let cellSize = CGSize(width: 90, height: 88)
        private let reelGap:  CGFloat = 8
        private let wins: [(payline: SlotPayline, symbol: Int)] = [
            (payline: .middle,   symbol: SlotSymbol.moon.rawValue),
            (payline: .diagDown, symbol: SlotSymbol.wild.rawValue),
        ]

        var body: some View {
            ZStack {
                Color(red: 0.04, green: 0.02, blue: 0.08).ignoresSafeArea()

                // Ghost reel grid for visual reference
                HStack(spacing: reelGap) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                            .frame(width: cellSize.width, height: cellSize.height * 3)
                    }
                }

                SlotPaylineOverlay(wins: wins, cellSize: cellSize, reelGap: reelGap)
                    .frame(
                        width:  cellSize.width * 3 + reelGap * 2,
                        height: cellSize.height * 3
                    )
            }
        }
    }
    return PreviewWrapper()
}
