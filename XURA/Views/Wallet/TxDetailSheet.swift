import SwiftUI

struct TxDetailSheet: View {
    let tx: XrplTxRecord

    @State private var copiedHash = false
    @State private var copiedFrom = false
    @State private var copiedTo   = false

    private var amountText: String {
        guard let drops = tx.amountDrops, drops > 0 else { return "—" }
        let xrp = Double(drops) / 1_000_000
        let sign = tx.isIncoming ? "+" : "−"
        if xrp.truncatingRemainder(dividingBy: 1) == 0 { return "\(sign)\(Int(xrp)) XRP" }
        return String(format: "\(sign)%.2f XRP", xrp)
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .medium
        return f
    }()

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.03, blue: 0.10).ignoresSafeArea()

            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.xuraGlassBorder)
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                ScrollView {
                    VStack(spacing: 20) {

                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(badgeColor.opacity(0.14))
                                    .frame(width: 52, height: 52)
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(badgeColor.opacity(0.30), lineWidth: 1)
                                    .frame(width: 52, height: 52)
                                Image(systemName: iconName)
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundColor(badgeColor)
                            }
                            .shadow(color: badgeColor.opacity(kind.glowOpacity), radius: kind.glowRadius, x: 0, y: 0)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(typeLabel)
                                    .font(.montserrat(18, weight: .bold))
                                    .foregroundColor(.xuraTextPrimary)
                                Text(tx.result == "tesSUCCESS" ? "Confirmed" : tx.result)
                                    .font(.xuraMicro)
                                    .foregroundColor(tx.result == "tesSUCCESS" ? .xuraSuccess : .xuraError)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 24)

                        Text(tx.txType == "Payment" ? amountText : tx.txType)
                            .font(.montserrat(32, weight: .bold))
                            .foregroundColor(amountColor)
                            .padding(.horizontal, 24)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(spacing: 0) {
                            addressRow("From", value: tx.account, copied: $copiedFrom)
                            if let dest = tx.destination {
                                Divider().background(Color.xuraGlassBorder)
                                addressRow("To", value: dest, copied: $copiedTo)
                            }
                            Divider().background(Color.xuraGlassBorder)
                            detailRow("Date", value: Self.dateFmt.string(from: tx.date))
                        }
                        .xuraGlassCard()
                        .padding(.horizontal, 24)

                        gameDetailsSection
                            .padding(.horizontal, 24)

                        VStack(alignment: .leading, spacing: 8) {
                            Text("TRANSACTION HASH")
                                .font(.montserrat(10, weight: .bold))
                                .tracking(1.5)
                                .foregroundColor(.xuraTextTertiary)
                            HStack(spacing: 8) {
                                Text(tx.hash)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.xuraTextTertiary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                copyButton(value: tx.hash, copied: $copiedHash)
                            }
                        }
                        .padding(16)
                        .xuraGlassCard()
                        .padding(.horizontal, 24)

                        Link(destination: explorerURL) {
                            HStack {
                                Spacer()
                                Label("View on XRPL Explorer", systemImage: "safari.fill")
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraCyan)
                                Spacer()
                            }
                            .frame(height: 56)
                            .xuraActionCard(border: .xuraCyan)
                            .padding(.horizontal, 24)
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 32)
                    }
                }
            }
        }
    }

    // MARK: - Game details dispatch

    @ViewBuilder
    private var gameDetailsSection: some View {
        switch kind {
        case .slotBet:
            if let memo = tx.memoData { slotBetCard(memo: memo) }
        case .rouletteBet:
            if let memo = tx.memoData { rouletteBetCard(memo: memo) }
        case .slotWin:
            if let memo = tx.memoData { slotResultCard(memo: memo, isWin: true) }
        case .slotLose:
            if let memo = tx.memoData { slotResultCard(memo: memo, isWin: false) }
        case .rouletteWin:
            if let memo = tx.memoData { rouletteResultCard(memo: memo, isWin: true) }
        case .rouletteLose:
            if let memo = tx.memoData { rouletteResultCard(memo: memo, isWin: false) }
        case .referralReward:
            if let memo = tx.memoData {
                let amt = memo.components(separatedBy: ":").last ?? ""
                gameCard(title: "REFERRAL", icon: "gift.fill", color: .xuraGold) {
                    HStack {
                        Text("Reward").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                        Spacer()
                        Text("+\(amt) XRP").font(.xuraCardTitle).foregroundColor(.xuraSuccess)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                }
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Slot bet card

    @ViewBuilder
    private func slotBetCard(memo: String) -> some View {
        let parts = memo.components(separatedBy: ":")
        let amt   = parts.count >= 2 ? parts[1] : ""
        let ref   = parts.count >= 3 ? parts[2] : "0"
        if !amt.isEmpty {
            gameCard(title: "SLOT BET", icon: "rectangle.split.3x1", color: .xuraPurple) {
                HStack {
                    Text("Bet").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Spacer()
                    Text("−\(amt) XRP").font(.xuraCardTitle).foregroundColor(.xuraPink)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
                if ref != "0" {
                    Divider().background(Color.xuraGlassBorder)
                    HStack {
                        Text("Referral").font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                        Spacer()
                        Text("#\(ref)").font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                }
            }
        }
    }

    // MARK: - Slot result card (3×3 reel grid)

    @ViewBuilder
    private func slotResultCard(memo: String, isWin: Bool) -> some View {
        let upper    = memo.uppercased()
        let parts    = upper.components(separatedBy: ":")
        let stopsStr = parts.count >= 2 ? parts[1] : ""
        let stopNums = stopsStr.components(separatedBy: ",")
            .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        let matrix: [[Int]] = stopNums.count == 3
            ? SlotReelStrip.buildMatrix(p0: stopNums[0], p1: stopNums[1], p2: stopNums[2]) : []
        let wins: [(payline: SlotPayline, symbol: Int)] = (isWin && !matrix.isEmpty)
            ? SlotReelStrip.evaluate(matrix: matrix) : []
        let winCells: Set<String> = Set(wins.flatMap { w in
            w.payline.cells.map { "\($0.row)-\($0.col)" }
        })
        let accent: Color = isWin ? .xuraGold : .xuraPurple

        gameCard(title: "SLOT RESULT",
                 icon: isWin ? "star.fill" : "rectangle.split.3x1",
                 color: accent) {
            if !matrix.isEmpty {
                VStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 4) {
                            ForEach(0..<3, id: \.self) { col in
                                let sym   = SlotSymbol(rawValue: matrix[row][col]) ?? .xrp
                                let isHit = winCells.contains("\(row)-\(col)")
                                slotCell(sym: sym, highlighted: isHit)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 14)
                Divider().background(Color.xuraGlassBorder)
            }
            HStack {
                Text("Outcome").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                Text(isWin ? "WIN" : "LOST")
                    .font(.montserrat(14, weight: .bold)).foregroundColor(accent)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            if !wins.isEmpty {
                ForEach(wins.indices, id: \.self) { i in
                    let w   = wins[i]
                    let sym = SlotSymbol(rawValue: w.symbol) ?? .xrp
                    Divider().background(Color.xuraGlassBorder)
                    HStack(spacing: 10) {
                        Image(systemName: sym.icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(sym.color)
                            .shadow(color: sym.color.opacity(0.6), radius: 4)
                        Text("\(sym.label)  ×\(sym.multiplier)")
                            .font(.xuraCardTitle).foregroundColor(sym.color)
                        Spacer()
                        Text(paylineName(w.payline))
                            .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
        }
    }

    private func slotCell(sym: SlotSymbol, highlighted: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(highlighted ? sym.color.opacity(0.18) : Color.xuraGlassFill)
            RoundedRectangle(cornerRadius: 8)
                .stroke(highlighted ? sym.color.opacity(0.75) : Color.xuraGlassBorder,
                        lineWidth: highlighted ? 1.5 : 0.5)
            VStack(spacing: 3) {
                Image(systemName: sym.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(sym.color)
                    .shadow(color: sym.color.opacity(highlighted ? 0.85 : 0.30), radius: highlighted ? 6 : 2)
                Text(sym.label)
                    .font(.montserrat(7, weight: .bold))
                    .foregroundColor(sym.color.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity).frame(height: 62)
    }

    private func paylineName(_ payline: SlotPayline) -> String {
        switch payline {
        case .middle:   return "Middle line"
        case .top:      return "Top line"
        case .bottom:   return "Bottom line"
        case .diagDown: return "Diagonal ↘"
        case .diagUp:   return "Diagonal ↗"
        }
    }

    // MARK: - Roulette bet card

    @ViewBuilder
    private func rouletteBetCard(memo: String) -> some View {
        let codes  = Self.parseBetCodes(memo)
        let ref    = parseRef(memo)
        let bets   = codes.map { (name: Self.betName($0.code), amount: $0.amount) }
        let hiNums = codes.reduce(into: Set<Int>()) { $0.formUnion(Self.betNums($1.code)) }
        let hiSide = codes.reduce(into: Set<RouletteSideBet>()) {
            if let s = Self.betSide($1.code) { $0.insert(s) }
        }
        if !bets.isEmpty {
            gameCard(title: "ROULETTE BET", icon: "chart.pie.fill", color: .xuraGold) {
                rouletteTable(hiNums: hiNums, hiSide: hiSide, highlightColor: .xuraGold)
                Divider().background(Color.xuraGlassBorder)
                ForEach(Array(bets.enumerated()), id: \.offset) { i, bet in
                    if i > 0 { Divider().background(Color.xuraGlassBorder) }
                    HStack {
                        Text(bet.name).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                        Spacer()
                        Text("−\(bet.amount) XRP").font(.xuraCardTitle).foregroundColor(.xuraPink)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                }
                if let ref, ref != "0" {
                    Divider().background(Color.xuraGlassBorder)
                    HStack {
                        Text("Referral").font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                        Spacer()
                        Text("#\(ref)").font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                }
            }
        }
    }

    // MARK: - Roulette result card

    @ViewBuilder
    private func rouletteResultCard(memo: String, isWin: Bool) -> some View {
        let rawResult = parseRouletteResult(memo)
        let hiNums    = Self.resultNums(rawResult)
        let hiSide    = Self.resultSide(rawResult)
        let accent: Color = isWin ? .xuraSuccess : .xuraPink
        let icon = isWin ? "star.circle.fill" : "minus.circle.fill"

        gameCard(title: "ROULETTE RESULT", icon: icon, color: accent) {
            rouletteTable(hiNums: hiNums, hiSide: hiSide, highlightColor: accent)
            Divider().background(Color.xuraGlassBorder)
            HStack {
                Text("Outcome").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                Text(isWin ? "WIN" : "LOST")
                    .font(.montserrat(14, weight: .bold)).foregroundColor(accent)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            if let r = rawResult {
                Divider().background(Color.xuraGlassBorder)
                HStack {
                    Text("Result").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Spacer()
                    Text(rouletteLabel(r)).font(.xuraCardTitle).foregroundColor(accent)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
        }
    }

    // MARK: - Roulette table  (mirrors RouletteGameView layout exactly)
    //
    //  [ dozen col ] [ number grid 12×3 ] [ column col ]
    //  [   outside bets: 1-18 EVEN ● ● ODD 19-36      ]

    // Number sets (match RouletteGameView private let)
    private static let redNums:   Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]
    private static let blackNums: Set<Int> = Set((1...36).filter { !redNums.contains($0) })
    private static let evenNums:  Set<Int> = Set((1...36).filter { $0 % 2 == 0 })
    private static let oddNums:   Set<Int> = Set((1...36).filter { $0 % 2 != 0 })
    private static let lowNums:   Set<Int> = Set(1...18)
    private static let highNums:  Set<Int> = Set(19...36)
    private static let doz1Nums:  Set<Int> = Set(1...12)
    private static let doz2Nums:  Set<Int> = Set(13...24)
    private static let doz3Nums:  Set<Int> = Set(25...36)
    private static let col1Nums:  Set<Int> = Set(stride(from: 1, through: 34, by: 3))
    private static let col2Nums:  Set<Int> = Set(stride(from: 2, through: 35, by: 3))
    private static let col3Nums:  Set<Int> = Set(stride(from: 3, through: 36, by: 3))

    private enum RouletteSideBet: Hashable {
        case red, black, even, odd, low, high
        case dozen1, dozen2, dozen3
        case col1, col2, col3
    }

    // Table constants (scaled down from game's 44/36/2 → 26/28/2)
    private static let tCellH: CGFloat = 26
    private static let tSideW: CGFloat = 28
    private static let tGap:   CGFloat = 2
    private static let tGroupH: CGFloat = 4 * tCellH + 3 * tGap  // 110 — same 4-row span as game

    @ViewBuilder
    private func rouletteTable(
        hiNums: Set<Int>,
        hiSide: Set<RouletteSideBet>,
        highlightColor: Color
    ) -> some View {
        let cH = Self.tCellH
        let sW = Self.tSideW
        let g  = Self.tGap
        let gH = Self.tGroupH

        VStack(spacing: g) {
            // ── Zero (full width including side panels) ────────────────
            rNumberCell(n: 0, hi: hiNums.contains(0), color: highlightColor)
                .frame(maxWidth: .infinity).frame(height: cH)

            // ── Dozen left │ Number grid │ Column right ─────────────────
            HStack(alignment: .top, spacing: g) {

                // Left: dozen bets — 3 groups each spanning 4 rows
                VStack(spacing: g) {
                    rSideVert("1–12",  hi: hiSide.contains(.dozen1), color: highlightColor,
                              fill: Color(red: 0.12, green: 0.06, blue: 0.22), w: sW, h: gH)
                    rSideVert("13–24", hi: hiSide.contains(.dozen2), color: highlightColor,
                              fill: Color(red: 0.12, green: 0.06, blue: 0.22), w: sW, h: gH)
                    rSideVert("25–36", hi: hiSide.contains(.dozen3), color: highlightColor,
                              fill: Color(red: 0.12, green: 0.06, blue: 0.22), w: sW, h: gH)
                }

                // Centre: numbers 1–36 in 12 rows × 3 cols (1,2,3 / 4,5,6 / … / 34,35,36)
                VStack(spacing: g) {
                    ForEach(0..<12, id: \.self) { row in
                        HStack(spacing: g) {
                            ForEach(1..<4, id: \.self) { col in
                                let n = row * 3 + col
                                rNumberCell(n: n, hi: hiNums.contains(n), color: highlightColor)
                                    .frame(maxWidth: .infinity).frame(height: cH)
                            }
                        }
                    }
                }

                // Right: column bets — c3 at top (aligns with rightmost number col),
                //                      c1 at bottom (aligns with leftmost number col)
                VStack(spacing: g) {
                    rSideVert("Col 3", hi: hiSide.contains(.col3), color: highlightColor,
                              fill: Color(red: 0.04, green: 0.16, blue: 0.30), w: sW, h: gH)
                    rSideVert("Col 2", hi: hiSide.contains(.col2), color: highlightColor,
                              fill: Color(red: 0.04, green: 0.16, blue: 0.30), w: sW, h: gH)
                    rSideVert("Col 1", hi: hiSide.contains(.col1), color: highlightColor,
                              fill: Color(red: 0.04, green: 0.16, blue: 0.30), w: sW, h: gH)
                }
            }

            // ── Outside bets row (full width) ─────────────────────────
            HStack(spacing: g) {
                rOutCell("1-18",  hi: hiSide.contains(.low),   color: highlightColor, fill: Color(white: 0.14))
                rOutCell("EVEN",  hi: hiSide.contains(.even),  color: highlightColor, fill: Color(white: 0.10))
                rOutCell("●",     hi: hiSide.contains(.red),   color: highlightColor,
                         fill: Color(red: 0.76, green: 0.07, blue: 0.12), fs: 14)
                rOutCell("●",     hi: hiSide.contains(.black), color: highlightColor,
                         fill: Color(red: 0.07, green: 0.03, blue: 0.03), fs: 14)
                rOutCell("ODD",   hi: hiSide.contains(.odd),   color: highlightColor, fill: Color(white: 0.10))
                rOutCell("19-36", hi: hiSide.contains(.high),  color: highlightColor, fill: Color(white: 0.14))
            }
            .frame(height: 30)
        }
        .padding(10)
    }

    // Number / zero cell — same fill colours as game (cellRed / cellBlack / cellGreen)
    private func rNumberCell(n: Int, hi: Bool, color: Color) -> some View {
        let base: Color = n == 0
            ? Color(red: 0.04, green: 0.44, blue: 0.16)
            : (Self.redNums.contains(n)
                ? Color(red: 0.76, green: 0.07, blue: 0.12)
                : Color(red: 0.07, green: 0.03, blue: 0.03))
        return ZStack {
            RoundedRectangle(cornerRadius: 3).fill(hi ? color.opacity(0.28) : base)
            RoundedRectangle(cornerRadius: 3)
                .stroke(hi ? color : Color.white.opacity(0.10), lineWidth: hi ? 1.5 : 0.5)
                .shadow(color: hi ? color.opacity(0.65) : .clear, radius: 5)
            Text("\(n)")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundColor(hi ? color : Color.xuraGold)
                .shadow(color: hi ? color.opacity(0.55) : .clear, radius: 3)
        }
    }

    // Dozen / column cell — tall, text rotated -90° (same as game's sideCell)
    @ViewBuilder
    private func rSideVert(_ label: String, hi: Bool, color: Color, fill: Color,
                            w: CGFloat, h: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3).fill(hi ? color.opacity(0.22) : fill)
            RoundedRectangle(cornerRadius: 3)
                .stroke(hi ? color : Color.white.opacity(0.14), lineWidth: hi ? 1.5 : 0.4)
                .shadow(color: hi ? color.opacity(0.55) : .clear, radius: 5)
            Text(label)
                .font(.system(size: 8, weight: hi ? .bold : .semibold, design: .rounded))
                .foregroundColor(hi ? color : Color.white.opacity(0.70))
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(width: h - 8)
                .rotationEffect(.degrees(-90))
                .frame(width: w - 4)
        }
        .frame(width: w, height: h)
    }

    // Outside bet cell — wide, short (same as game's outCell)
    @ViewBuilder
    private func rOutCell(_ label: String, hi: Bool, color: Color, fill: Color, fs: CGFloat = 8) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3).fill(hi ? color.opacity(0.22) : fill)
            RoundedRectangle(cornerRadius: 3)
                .stroke(hi ? color : Color.white.opacity(0.14), lineWidth: hi ? 1.5 : 0.4)
                .shadow(color: hi ? color.opacity(0.55) : .clear, radius: 5)
            Text(label)
                .font(.system(size: fs, weight: hi ? .bold : .semibold))
                .foregroundColor(hi ? color : Color.white.opacity(0.80))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Roulette highlight helpers

    private static func betNums(_ code: String) -> Set<Int> {
        let c = code.lowercased()
        if c == "r" || c == "red"                            { return redNums }
        if c == "b" || c == "black"                          { return blackNums }
        if c == "e" || c == "even"                           { return evenNums }
        if c == "o" || c == "odd"                            { return oddNums }
        if ["l","low","lo","1-18"].contains(c)               { return lowNums }
        if ["h","high","hi","19-36"].contains(c)             { return highNums }
        if ["d1","doz1","dozen1","1st12"].contains(c)        { return doz1Nums }
        if ["d2","doz2","dozen2","2nd12"].contains(c)        { return doz2Nums }
        if ["d3","doz3","dozen3","3rd12"].contains(c)        { return doz3Nums }
        if ["c1","col1","column1"].contains(c)               { return col1Nums }
        if ["c2","col2","column2"].contains(c)               { return col2Nums }
        if ["c3","col3","column3"].contains(c)               { return col3Nums }
        if c.hasPrefix("n"), let n = Int(c.dropFirst()), (0...36).contains(n) { return [n] }
        return []
    }

    private static func betSide(_ code: String) -> RouletteSideBet? {
        let c = code.lowercased()
        if c == "r" || c == "red"                            { return .red }
        if c == "b" || c == "black"                          { return .black }
        if c == "e" || c == "even"                           { return .even }
        if c == "o" || c == "odd"                            { return .odd }
        if ["l","low","lo","1-18"].contains(c)               { return .low }
        if ["h","high","hi","19-36"].contains(c)             { return .high }
        if ["d1","doz1","dozen1","1st12"].contains(c)        { return .dozen1 }
        if ["d2","doz2","dozen2","2nd12"].contains(c)        { return .dozen2 }
        if ["d3","doz3","dozen3","3rd12"].contains(c)        { return .dozen3 }
        if ["c1","col1","column1"].contains(c)               { return .col1 }
        if ["c2","col2","column2"].contains(c)               { return .col2 }
        if ["c3","col3","column3"].contains(c)               { return .col3 }
        return nil
    }

    private static func betName(_ code: String) -> String {
        let c = code.lowercased()
        if c == "r" || c == "red"                            { return "Red" }
        if c == "b" || c == "black"                          { return "Black" }
        if c == "e" || c == "even"                           { return "Even" }
        if c == "o" || c == "odd"                            { return "Odd" }
        if ["l","low","lo","1-18"].contains(c)               { return "1–18" }
        if ["h","high","hi","19-36"].contains(c)             { return "19–36" }
        if ["d1","doz1","dozen1","1st12"].contains(c)        { return "1st Dozen" }
        if ["d2","doz2","dozen2","2nd12"].contains(c)        { return "2nd Dozen" }
        if ["d3","doz3","dozen3","3rd12"].contains(c)        { return "3rd Dozen" }
        if ["c1","col1","column1"].contains(c)               { return "Column 1" }
        if ["c2","col2","column2"].contains(c)               { return "Column 2" }
        if ["c3","col3","column3"].contains(c)               { return "Column 3" }
        if c.hasPrefix("n"), let n = Int(c.dropFirst())      { return "Number \(n)" }
        return code.uppercased()
    }

    private static func resultNums(_ raw: String?) -> Set<Int> {
        guard let r = raw?.uppercased().trimmingCharacters(in: .whitespaces) else { return [] }
        if r == "R" { return redNums }
        if r == "B" { return blackNums }
        if let n = Int(r), (0...36).contains(n) { return [n] }
        return []
    }

    // For a winning number show all outside-bet categories it belongs to
    private static func resultSide(_ raw: String?) -> Set<RouletteSideBet> {
        guard let r = raw?.uppercased().trimmingCharacters(in: .whitespaces) else { return [] }
        if r == "R" { return [.red] }
        if r == "B" { return [.black] }
        guard let n = Int(r), n > 0, n <= 36 else { return [] }
        var s: Set<RouletteSideBet> = []
        s.insert(redNums.contains(n) ? .red    : .black)
        s.insert(n % 2 == 0         ? .even   : .odd)
        s.insert(n <= 18            ? .low    : .high)
        if doz1Nums.contains(n)      { s.insert(.dozen1) }
        else if doz2Nums.contains(n) { s.insert(.dozen2) }
        else                         { s.insert(.dozen3) }
        if col1Nums.contains(n)      { s.insert(.col1) }
        else if col2Nums.contains(n) { s.insert(.col2) }
        else                         { s.insert(.col3) }
        return s
    }

    // MARK: - Parsers

    private static func parseBetCodes(_ memo: String) -> [(code: String, amount: String)] {
        let upper = memo.uppercased()
        guard upper.hasPrefix("RLT:") else { return [] }
        let parts = memo.components(separatedBy: ":")
        guard parts.count >= 2 else { return [] }
        return parts[1].split(separator: ",").compactMap { item in
            let bp = item.split(separator: "@").map(String.init)
            guard bp.count >= 2, let code = bp.first, let amt = bp.last else { return nil }
            return (code: code.uppercased(), amount: amt)
        }
    }

    private func parseBets(_ memo: String) -> [(name: String, amount: String)] {
        Self.parseBetCodes(memo).map { (name: Self.betName($0.code), amount: $0.amount) }
    }

    private func parseRef(_ memo: String) -> String? {
        let parts = memo.components(separatedBy: ":")
        return parts.count >= 3 ? parts[2] : nil
    }

    private func parseRouletteResult(_ memo: String) -> String? {
        let upper = memo.uppercased()
        if upper.hasPrefix("RLT:") {
            let parts = memo.components(separatedBy: ":")
            guard parts.count >= 2 else { return nil }
            let second = parts[1].uppercased()
            if !second.isEmpty && second != "WIN" && second != "LOSE" { return parts[1] }
        }
        if upper.hasPrefix("WIN:") || upper.hasPrefix("LOSE:") {
            let parts = memo.components(separatedBy: ":")
            if parts.count >= 2 { return parts[1] }
        }
        return nil
    }

    private func rouletteLabel(_ raw: String) -> String {
        let u = raw.uppercased().trimmingCharacters(in: .whitespaces)
        if u == "R" { return "Red" }
        if u == "B" { return "Black" }
        if let n = Int(u) { return "Number \(n)" }
        return raw
    }

    // MARK: - Generic card shell

    @ViewBuilder
    private func gameCard<Content: View>(
        title: String, icon: String, color: Color,
        @ViewBuilder rows: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(color)
                Text(title)
                    .font(.montserrat(10, weight: .bold))
                    .tracking(1.5)
                    .foregroundColor(.xuraTextTertiary)
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            Divider().background(Color.xuraGlassBorder)
            rows()
        }
        .xuraGlassCard()
    }

    // MARK: - Row builders

    @ViewBuilder
    private func addressRow(_ label: String, value: String, copied: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.montserrat(10, weight: .bold)).tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
                Text(value)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.xuraTextPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            copyButton(value: value, copied: copied)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func detailRow(_ label: String, value: String, color: Color = .xuraTextPrimary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.montserrat(10, weight: .bold)).tracking(1.2)
                .foregroundColor(.xuraTextTertiary)
            Text(value).foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func copyButton(value: String, copied: Binding<Bool>) -> some View {
        Button {
            UiSoundPlayer.shared.play(.copy)
            UIPasteboard.general.string = value
            withAnimation { copied.wrappedValue = true }
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                withAnimation { copied.wrappedValue = false }
            }
        } label: {
            Image(systemName: copied.wrappedValue ? "checkmark.circle.fill" : "doc.on.doc")
                .foregroundColor(copied.wrappedValue ? .xuraSuccess : .xuraTextTertiary)
                .font(.system(size: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private var kind: TxKind {
        tx.result == "tesSUCCESS" ? TxKind.classify(tx) : .other(tx.txType)
    }

    private var explorerURL: URL {
        let base = UserPrefs.isMainnet
            ? "https://livenet.xrpl.org/transactions/"
            : "https://testnet.xrpl.org/transactions/"
        return URL(string: base + tx.hash)!
    }

    private var badgeColor: Color  { tx.result != "tesSUCCESS" ? .xuraError : kind.iconColor }
    private var iconName: String   { kind.iconName }
    private var typeLabel: String  { kind.label }
    private var amountColor: Color { kind.amountColor(isIncoming: tx.isIncoming) }
}
