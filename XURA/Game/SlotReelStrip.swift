import Foundation

// MARK: - Reel Strip

struct SlotReelStrip {

    // 84-position master strip per spec (weights: XRP×30, RKT×20, MOON×15, DIA×10, WHAL×5, WILD×3, JKPT×1)
    static let base: [Int] = [
        0, 1, 0, 2, 0, 1, 0, 3, 0, 1,   // 0–9
        2, 0, 1, 0, 4, 2, 0, 1, 3, 0,   // 10–19
        1, 2, 0, 6, 1, 0, 3, 2, 0, 1,   // 20–29
        0, 2, 3, 0, 1, 4, 2, 0, 1, 3,   // 30–39
        0, 2, 1, 0, 5, 2, 0, 3, 1, 0,   // 40–49
        6, 2, 0, 1, 3, 0, 2, 4, 1, 0,   // 50–59
        3, 2, 0, 1, 0, 2, 6, 3, 0, 1,   // 60–69
        2, 0, 4, 1, 0, 3, 2, 1, 0, 4,   // 70–79
        1, 0, 1, 0                         // 80–83
    ]

    static let left:   [Int] = base                    // shift  0
    static let center: [Int] = rotate(base, by: 28)    // shift +28
    static let right:  [Int] = rotate(base, by: 56)    // shift +56

    // rotate[i] = src[(i + by) % 84]
    static func rotate(_ src: [Int], by offset: Int) -> [Int] {
        let n = src.count
        return (0..<n).map { src[($0 + offset) % n] }
    }

    // MARK: - Matrix

    // Build 3×3 visible matrix from three stop positions.
    // matrix[row][col]: row 0 = top, row 1 = mid, row 2 = bottom.
    static func buildMatrix(p0: Int, p1: Int, p2: Int) -> [[Int]] {
        (0..<3).map { row in
            [
                left  [(p0 + row - 1 + 84) % 84],
                center[(p1 + row - 1 + 84) % 84],
                right [(p2 + row - 1 + 84) % 84]
            ]
        }
    }

    // MARK: - Win resolution

    // Returns the matching symbol ID (≥0) for a winning line, or -1 for no win.
    // Wild (6) substitutes for any number of missing symbols on the line:
    //   1 Wild + 2 same  → win with those symbol's multiplier
    //   2 Wilds + 1 any  → win with that symbol's multiplier
    //   3 Wilds           → NO win (Wild has no multiplier of its own)
    static func resolveWin(_ sym0: Int, _ sym1: Int, _ sym2: Int) -> Int {
        var found = -1
        for sym in [sym0, sym1, sym2] {
            if sym == 6 { continue }           // Wild skips — substitutes silently
            if found == -1 { found = sym }
            else if found != sym { return -1 } // two different real symbols — no win
        }
        return found   // -1 if all three were Wild
    }

    // Check all 5 paylines; return winning lines with their symbol IDs.
    static func evaluate(matrix: [[Int]]) -> [(payline: SlotPayline, symbol: Int)] {
        SlotPayline.allCases.compactMap { line in
            let syms = line.cells.map { matrix[$0.row][$0.col] }
            let sym  = resolveWin(syms[0], syms[1], syms[2])
            return sym >= 0 ? (payline: line, symbol: sym) : nil
        }
    }

    // MARK: - Visual order

    // Builds the 7-symbol visual reel order from the 3 visible cells.
    // order[0]=top, order[1]=mid, order[2]=bot; positions 3-6 = remaining symbols.
    static func buildVisualOrder(top: Int, mid: Int, bot: Int) -> [Int] {
        var order  = [top, mid, bot]
        var placed = Set(order)
        for sym in 0...6 where !placed.contains(sym) {
            order.append(sym)
            placed.insert(sym)
            if order.count == 7 { break }
        }
        return order
    }

    // Initial visual orders used during idle spin (before result arrives)
    static let idleLeft:   [Int] = [0, 2, 4, 1, 5, 3, 6]
    static let idleCenter: [Int] = [3, 0, 5, 2, 6, 1, 4]
    static let idleRight:  [Int] = [5, 1, 3, 6, 0, 4, 2]

    // MARK: - TRIAL simulation

    // Generates random stops, builds matrix, checks win — mirrors server logic.
    static func trialSpin(betAmount: Double) -> SlotSpinResult {
        let p0 = Int.random(in: 0...83)
        let p1 = Int.random(in: 0...83)
        let p2 = Int.random(in: 0...83)
        let matrix = buildMatrix(p0: p0, p1: p1, p2: p2)
        let wins   = evaluate(matrix: matrix)
        let payout = wins.reduce(0.0) { acc, w in
            acc + betAmount * Double(SlotSymbol(rawValue: w.symbol)?.multiplier ?? 0)
        }
        return SlotSpinResult(
            stops:     [p0, p1, p2],
            matrix:    matrix,
            wins:      wins,
            payout:    payout,
            isWin:     !wins.isEmpty
        )
    }
}

// MARK: - Result model

struct SlotSpinResult {
    let stops:  [Int]           // [p0, p1, p2]
    let matrix: [[Int]]         // 3×3
    let wins:   [(payline: SlotPayline, symbol: Int)]
    let payout: Double          // XRP to credit (0 if no win)
    let isWin:  Bool
}
