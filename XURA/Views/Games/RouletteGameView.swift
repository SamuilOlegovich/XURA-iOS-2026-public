import SwiftUI

// MARK: - Constants

private let rouletteRed: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

// Rows in real roulette table order (top→bottom on the felt)
private let tableTop: [Int] = [3,6,9,12,15,18,21,24,27,30,33,36]
private let tableMid: [Int] = [2,5,8,11,14,17,20,23,26,29,32,35]
private let tableBot: [Int] = [1,4,7,10,13,16,19,22,25,28,31,34]

// Cell dimensions
private let numW:   CGFloat = 32   // number cell width
private let numH:   CGFloat = 36   // number cell height
private let gap:    CGFloat = 2    // spacing between cells
private let zeroW:  CGFloat = 36   // zero cell width
private let colW:   CGFloat = 36   // column bet cell width

// numRowW = 12 * numW + 11 * gap
private var numRowW: CGFloat { 12 * numW + 11 * gap }          // 406
private var zeroH:   CGFloat { 3 * numH + 2 * gap }            // 112
private var dozenW:  CGFloat { (numRowW - 2 * gap) / 3 }       // ~134
private var outsideW: CGFloat { (numRowW - 5 * gap) / 6 }      // ~66

struct RouletteGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var bets: [String: Double] = [:]
    @State private var chipStr  = "1.0"
    @State private var errorMsg = ""
    @State private var isBetting = false
    @FocusState private var chipFocused: Bool

    private var chipAmount: Double {
        guard let d = Double(chipStr.replacingOccurrences(of: ",", with: ".")), d >= 0.1 else { return 0 }
        return ((d * 10).rounded()) / 10
    }
    private var totalBet: Double { bets.values.reduce(0, +) }
    private var canSpin: Bool {
        !bets.isEmpty && totalBet >= 0.1 && totalBet <= 100 && coordinator.wallet != nil
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            VStack(spacing: 0) {
                modeBadge.padding(.top, 12).padding(.bottom, 8)

                // Real roulette table (horizontal scroll)
                ScrollView(.horizontal, showsIndicators: false) {
                    rouletteTable.padding(8)
                }

                Spacer(minLength: 4)

                // Chip selector + manual input
                chipSection.padding(.horizontal, 24).padding(.bottom, 8)

                // Active bets summary
                if !bets.isEmpty { betsSummary.padding(.horizontal, 24).padding(.bottom, 6) }

                // Error
                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .font(.xuraMicro).foregroundColor(.xuraError)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24).padding(.bottom, 6)
                }

                // Total + clear + SPIN
                bottomBar.padding(.horizontal, 24).padding(.bottom, 40)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("ROULETTE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { coordinator.push(.rulesRoulette) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraGold)
                }
            }
        }
        .onTapGesture { chipFocused = false }
    }

    // MARK: - Roulette table

    private var rouletteTable: some View {
        VStack(spacing: gap) {
            // ── Main grid: 0 | numbers | 2:1 ──────────────────────────────
            HStack(alignment: .top, spacing: gap) {
                // Zero
                betCell(code: "n0", label: "0",
                        fill: Color(red: 0.05, green: 0.45, blue: 0.15))
                    .frame(width: zeroW, height: zeroH)
                    .cornerRadius(4)

                // Number grid (3 rows)
                VStack(spacing: gap) {
                    rowCells(tableTop)
                    rowCells(tableMid)
                    rowCells(tableBot)
                }

                // Column bets (2:1)
                VStack(spacing: gap) {
                    betCell(code: "c3", label: "2:1",
                            fill: Color(red: 0.05, green: 0.25, blue: 0.40))
                        .frame(width: colW, height: numH)
                    betCell(code: "c2", label: "2:1",
                            fill: Color(red: 0.05, green: 0.25, blue: 0.40))
                        .frame(width: colW, height: numH)
                    betCell(code: "c1", label: "2:1",
                            fill: Color(red: 0.05, green: 0.25, blue: 0.40))
                        .frame(width: colW, height: numH)
                }
            }

            // ── Dozens ─────────────────────────────────────────────────────
            HStack(spacing: 0) {
                Color.clear.frame(width: zeroW + gap)
                HStack(spacing: gap) {
                    betCell(code: "d1", label: "1ST 12",
                            fill: Color(red: 0.22, green: 0.10, blue: 0.42))
                        .frame(width: dozenW, height: 28)
                    betCell(code: "d2", label: "2ND 12",
                            fill: Color(red: 0.22, green: 0.10, blue: 0.42))
                        .frame(width: dozenW, height: 28)
                    betCell(code: "d3", label: "3RD 12",
                            fill: Color(red: 0.22, green: 0.10, blue: 0.42))
                        .frame(width: dozenW, height: 28)
                }
                Color.clear.frame(width: gap + colW)
            }

            // ── Outside bets ───────────────────────────────────────────────
            HStack(spacing: 0) {
                Color.clear.frame(width: zeroW + gap)
                HStack(spacing: gap) {
                    betCell(code: "l", label: "1–18",   fill: Color(white: 0.16)).frame(width: outsideW, height: 28)
                    betCell(code: "e", label: "EVEN",   fill: Color(white: 0.12)).frame(width: outsideW, height: 28)
                    betCell(code: "r", label: "RED",
                            fill: Color(red: 0.62, green: 0.07, blue: 0.10)).frame(width: outsideW, height: 28)
                    betCell(code: "b", label: "BLACK",  fill: Color(white: 0.06)).frame(width: outsideW, height: 28)
                    betCell(code: "o", label: "ODD",    fill: Color(white: 0.12)).frame(width: outsideW, height: 28)
                    betCell(code: "h", label: "19–36",  fill: Color(white: 0.16)).frame(width: outsideW, height: 28)
                }
                Color.clear.frame(width: gap + colW)
            }
        }
    }

    // MARK: - Row of number cells

    @ViewBuilder
    private func rowCells(_ numbers: [Int]) -> some View {
        HStack(spacing: gap) {
            ForEach(numbers, id: \.self) { n in
                let isRed = rouletteRed.contains(n)
                betCell(
                    code: "n\(n)", label: "\(n)",
                    fill: isRed ? Color(red: 0.65, green: 0.08, blue: 0.12) : Color(white: 0.11)
                )
                .frame(width: numW, height: numH)
            }
        }
    }

    // MARK: - Bet cell (tap toggles bet)

    @ViewBuilder
    private func betCell(code: String, label: String, fill: Color) -> some View {
        let hasBet = bets[code] != nil
        Button {
            chipFocused = false
            withAnimation(.easeInOut(duration: 0.15)) {
                if bets[code] != nil {
                    bets.removeValue(forKey: code)
                } else {
                    guard chipAmount >= 0.1 else { errorMsg = "Set chip value ≥ 0.1 XRP"; return }
                    let newTotal = totalBet + chipAmount
                    guard newTotal <= 100 else { errorMsg = "Max total bet is 100 XRP"; return }
                    errorMsg = ""
                    bets[code] = chipAmount
                }
            }
        } label: {
            ZStack {
                fill
                if hasBet {
                    Color.xuraGold.opacity(0.25)
                }
                VStack(spacing: 1) {
                    Text(label)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if hasBet, let v = bets[code] {
                        Text(String(format: "%.1f", v))
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.xuraGold)
                    }
                }
                .padding(2)
            }
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(hasBet ? Color.xuraGold : Color.white.opacity(0.18), lineWidth: hasBet ? 1.2 : 0.4)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: hasBet)
    }

    // MARK: - Chip section

    private let presets: [Double] = [0.1, 0.5, 1, 5, 10]

    private var chipSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CHIP VALUE (XRP)")
                .font(.montserrat(10, weight: .bold)).tracking(1.4)
                .foregroundColor(.xuraTextTertiary)

            HStack(spacing: 8) {
                // Manual input
                TextField("", text: $chipStr,
                          prompt: Text("1.0").foregroundColor(.xuraTextTertiary))
                    .font(.montserrat(15, weight: .bold))
                    .foregroundColor(.xuraGold)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .focused($chipFocused)
                    .frame(width: 64, height: 36)
                    .background(Color.xuraGlassFill)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(chipFocused ? Color.xuraGold : Color.xuraGlassBorder, lineWidth: 0.8))
                    .onChange(of: chipStr) { _, _ in errorMsg = "" }

                // Presets
                ForEach(presets, id: \.self) { c in
                    let label = c < 1 ? String(format: "%.1f", c) : String(Int(c))
                    let active = chipAmount == c
                    Button { chipStr = label } label: {
                        Text(label)
                            .font(.montserrat(11, weight: .bold))
                            .foregroundColor(active ? .xuraBlack : .xuraTextPrimary)
                            .frame(maxWidth: .infinity).frame(height: 36)
                            .background(active ? Color.xuraGold : Color.xuraGlassFill)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.12), value: active)
                }
            }
        }
    }

    // MARK: - Active bets summary

    private var betsSummary: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(bets.sorted(by: { $0.key < $1.key }), id: \.key) { code, amount in
                    HStack(spacing: 4) {
                        Text(betLabel(code))
                            .font(.montserrat(10, weight: .bold))
                            .foregroundColor(.xuraTextPrimary)
                        Text(String(format: "%.1f", amount))
                            .font(.montserrat(10, weight: .bold))
                            .foregroundColor(.xuraGold)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(Color.xuraGlassFill)
                    .clipShape(Capsule())
                    .onTapGesture {
                        withAnimation { _ = bets.removeValue(forKey: code) }
                    }
                }
            }
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 12) {
            // Total
            VStack(alignment: .leading, spacing: 2) {
                Text("TOTAL")
                    .font(.montserrat(9, weight: .bold)).tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
                Text(String(format: "%.1f XRP", totalBet))
                    .font(.montserrat(16, weight: .bold))
                    .foregroundColor(totalBet > 0 ? .xuraGold : .xuraTextTertiary)
            }

            // Clear
            if !bets.isEmpty {
                Button {
                    withAnimation { bets.removeAll(); errorMsg = "" }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.xuraError).font(.title3)
                }
                .buttonStyle(.plain)
            }

            Spacer()

            // Spin button
            Button { Task { await performSpin() } } label: {
                ZStack {
                    if isBetting { ProgressView().tint(.xuraBlack) }
                    else {
                        Text(canSpin ? "SPIN" : "SELECT BETS")
                            .font(.xuraCardTitle)
                            .foregroundColor(canSpin ? .xuraBlack : .xuraTextTertiary)
                    }
                }
                .frame(width: 140, height: 52)
                .background(canSpin ? Color.xuraGold : Color.xuraGlassFill)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .disabled(!canSpin || isBetting)
            .animation(.easeInOut(duration: 0.2), value: canSpin)
        }
    }

    // MARK: - Mode badge

    private var modeBadge: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 6) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 8, height: 8)
            Text(live ? "LIVE MODE" : "TRIAL MODE")
                .font(.montserrat(11, weight: .bold)).tracking(1.2)
                .foregroundColor(live ? .xuraSuccess : .xuraWarning)
        }
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background((live ? Color.xuraSuccess : Color.xuraWarning).opacity(0.12))
        .clipShape(Capsule())
    }

    // MARK: - Helpers

    private func betLabel(_ code: String) -> String {
        switch code {
        case "r": return "RED"
        case "b": return "BLACK"
        case "e": return "EVEN"
        case "o": return "ODD"
        case "l": return "1–18"
        case "h": return "19–36"
        case "d1": return "1ST 12"
        case "d2": return "2ND 12"
        case "d3": return "3RD 12"
        case "c1": return "COL 1"
        case "c2": return "COL 2"
        case "c3": return "COL 3"
        default: return code.hasPrefix("n") ? "#\(code.dropFirst())" : code
        }
    }

    // MARK: - Spin

    private func performSpin() async {
        guard let wallet = coordinator.wallet,
              let address = UserPrefs.walletAddress else {
            errorMsg = "Wallet not loaded."
            return
        }
        guard !bets.isEmpty else { return }

        isBetting = true
        errorMsg  = ""
        chipFocused = false

        let ref     = UserPrefs.referralCode
        let betsStr = bets.map { "\($0.key)@\(String(format: "%.1f", $0.value))" }
                         .sorted().joined(separator: ",")
        let memo    = "BET:R:\(betsStr):\(ref)"
        let drops   = UInt64(((totalBet * 10).rounded() * 100_000))

        do {
            try await XrplWebSocket.shared.connect(subscribeAccount: address)

            async let infoTask   = XrplClient.fetchAccountInfo(address: wallet.address)
            async let feeTask    = XrplClient.fetchFee()
            async let ledgerTask = XrplClient.fetchCurrentLedgerIndex()
            let (info, fee, ledger) = try await (infoTask, feeTask, ledgerTask)

            let params = XrplTxSigner.PaymentParams(
                wallet: wallet,
                destination: NetworkConfig.serverColorRoulette,
                destinationTag: nil,
                amountDrops: drops,
                feeDrops: fee,
                sequence: info.sequence,
                lastLedgerSequence: ledger + 4,
                memoData: Data(memo.utf8),
                memoType: Data("text/plain".utf8)
            )
            let blob = try XrplTxSigner.sign(params)
            _ = try await XrplClient.submit(txBlob: blob)

            let display = String(format: "%.1f XRP", totalBet)
            coordinator.push(.flasher(winNumber: nil, isWin: false, amount: display))
        } catch {
            errorMsg = error.localizedDescription
        }

        isBetting = false
    }
}

#Preview {
    NavigationStack {
        RouletteGameView()
            .environment(AppCoordinator())
    }
}
