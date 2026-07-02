import SwiftUI

// MARK: - Layout constants

private let rouletteRed: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

private let cellH:   CGFloat = 40    // number cell height
private let cellGap: CGFloat = 2     // gap between cells
private let sideW:   CGFloat = 38    // dozen / column-bet column width
private let groupH:  CGFloat = 4 * 40 + 3 * 2   // 166 – spans 4 rows

// MARK: - View

struct RouletteGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var bets: [String: Double] = [:]
    @State private var chipStr   = "1.0"
    @State private var errorMsg  = ""
    @State private var isBetting = false
    @FocusState private var chipFocused: Bool

    private var chipAmount: Double { parseBetAmount(chipStr) }
    private var totalBet: Double { bets.values.reduce(0, +) }
    private var canSpin: Bool {
        !bets.isEmpty && totalBet >= 0.1 && totalBet <= 100 && coordinator.wallet != nil
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                modeBadge.padding(.top, 8).padding(.bottom, 4)

                // ── Scrollable: table + chip input ───────────────────────────
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 0) {
                        Text("Enter chip value · then tap cells to bet")
                            .font(.montserrat(10, weight: .semibold))
                            .foregroundColor(.xuraTextTertiary)
                            .padding(.bottom, 8)

                        tableLayout.padding(.horizontal, 6)

                        outsideBetsRow
                            .padding(.horizontal, 6)
                            .padding(.top, cellGap)
                            .padding(.bottom, 12)

                        chipSection.padding(.horizontal, 20).padding(.bottom, 6)

                        if !bets.isEmpty {
                            betSummaryRow.padding(.horizontal, 20).padding(.bottom, 4)
                        }

                        if !errorMsg.isEmpty {
                            Text(errorMsg)
                                .font(.xuraMicro).foregroundColor(.xuraError)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 20).padding(.bottom, 4)
                        }

                        Spacer(minLength: 8)
                    }
                }

                // ── Spin button fixed at the bottom ──────────────────────────
                Divider().background(Color.xuraGlassBorder)
                spinButton.padding(.horizontal, 20).padding(.vertical, 12)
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

    // MARK: - Table layout
    //
    // ┌──────────────── 0 (full width) ─────────────────┐
    // │ 1–12 │  1  │  2  │  3  │ 2:1 │
    // │      │  4  │  5  │  6  │     │
    // │      │  7  │  8  │  9  │     │
    // │      │ 10  │ 11  │ 12  │     │
    // │ 13–24│ 13  │ 14  │ 15  │ 2:1 │ …
    // └──────── 1-18 │ EVEN │ ● │ ● │ ODD │ 19-36 ──────┘

    private var tableLayout: some View {
        VStack(spacing: cellGap) {

            // ── Zero row: spans the FULL table width ──────────────────────────
            betCell(code: "n0", label: "0",
                    fill: Color(red: 0.04, green: 0.42, blue: 0.14))
                .frame(height: cellH).frame(maxWidth: .infinity)

            // ── Number rows + side panels ──────────────────────────────────────
            HStack(alignment: .top, spacing: cellGap) {

                // Left: dozen bets — flush with row 1 (no top spacer)
                VStack(spacing: cellGap) {
                    sideCell(code: "d1", label: "1–12",
                             fill: Color(red: 0.20, green: 0.10, blue: 0.38))
                    sideCell(code: "d2", label: "13–24",
                             fill: Color(red: 0.20, green: 0.10, blue: 0.38))
                    sideCell(code: "d3", label: "25–36",
                             fill: Color(red: 0.20, green: 0.10, blue: 0.38))
                }

                // Centre: numbers 1–36 in 12 rows × 3 cols
                VStack(spacing: cellGap) {
                    ForEach(0..<12, id: \.self) { row in
                        HStack(spacing: cellGap) {
                            ForEach(1..<4, id: \.self) { col in
                                let n = row * 3 + col
                                betCell(
                                    code: "n\(n)", label: "\(n)",
                                    fill: rouletteRed.contains(n)
                                        ? Color(red: 0.46, green: 0.03, blue: 0.07)
                                        : Color(white: 0.05)
                                )
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: cellH)
                    }
                }

                // Right: column bets (2:1) — flush with row 1 (no top spacer)
                VStack(spacing: cellGap) {
                    sideCell(code: "c3", label: "2:1",
                             fill: Color(red: 0.05, green: 0.22, blue: 0.40))
                    sideCell(code: "c2", label: "2:1",
                             fill: Color(red: 0.05, green: 0.22, blue: 0.40))
                    sideCell(code: "c1", label: "2:1",
                             fill: Color(red: 0.05, green: 0.22, blue: 0.40))
                }
            }
        }
    }

    // MARK: - Outside bets (full table width — same as zero)

    private var outsideBetsRow: some View {
        HStack(spacing: cellGap) {
            outCell(code: "l", label: "1-18",  fill: Color(white: 0.15))
            outCell(code: "e", label: "EVEN",   fill: Color(white: 0.11))
            outCell(code: "r", label: "●",
                    fill: Color(red: 0.46, green: 0.03, blue: 0.07), fontSize: 14)
            outCell(code: "b", label: "●",
                    fill: Color(white: 0.05), fontSize: 14)
            outCell(code: "o", label: "ODD",   fill: Color(white: 0.11))
            outCell(code: "h", label: "19-36", fill: Color(white: 0.15))
        }
    }

    // MARK: - Cell builders

    /// Standard number / zero cell (fills available width)
    @ViewBuilder
    private func betCell(code: String, label: String, fill: Color) -> some View {
        let active = bets[code] != nil
        Button { toggle(code) } label: {
            ZStack {
                fill
                if active { Color.xuraGold.opacity(0.26) }
                VStack(spacing: 0) {
                    Text(label)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.xuraGold)
                    if active, let v = bets[code] {
                        Text(String(format: "%.1f", v))
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.14),
                                  lineWidth: active ? 1.2 : 0.4)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: active)
    }

    /// Side cell: dozen or column bet (fixed sideW × groupH)
    @ViewBuilder
    private func sideCell(code: String, label: String, fill: Color) -> some View {
        let active = bets[code] != nil
        Button { toggle(code) } label: {
            ZStack {
                fill
                if active { Color.xuraGold.opacity(0.26) }
                VStack(spacing: 2) {
                    Text(label)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(-90))
                        .fixedSize()
                    if active, let v = bets[code] {
                        Text(String(format: "%.1f", v))
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .frame(width: sideW, height: groupH)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.14),
                                  lineWidth: active ? 1.2 : 0.4)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: active)
    }

    /// Outside bet cell (fills horizontal space, fixed height 28)
    @ViewBuilder
    private func outCell(code: String, label: String, fill: Color, fontSize: CGFloat = 8) -> some View {
        let active = bets[code] != nil
        Button { toggle(code) } label: {
            ZStack {
                fill
                if active { Color.xuraGold.opacity(0.26) }
                VStack(spacing: 0) {
                    Text(label)
                        .font(.system(size: fontSize, weight: .bold))
                        .foregroundColor(.white)
                    if active, let v = bets[code] {
                        Text(String(format: "%.1f", v))
                            .font(.system(size: 7, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .frame(maxWidth: .infinity).frame(height: 28)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.14),
                                  lineWidth: active ? 1.2 : 0.4)
            )
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: active)
    }

    // MARK: - Toggle bet helper

    private func toggle(_ code: String) {
        chipFocused = false
        withAnimation(.easeInOut(duration: 0.12)) {
            if bets[code] != nil {
                _ = bets.removeValue(forKey: code)
            } else {
                guard chipAmount >= 0.1 else { errorMsg = "Set chip ≥ 0.1 XRP"; return }
                guard totalBet + chipAmount <= 100 else { errorMsg = "Max total 100 XRP"; return }
                errorMsg = ""
                bets[code] = chipAmount
            }
        }
    }

    // MARK: - Chip section

    private let presets: [Double] = [0.1, 0.5, 1, 5, 10, 20]

    private var chipSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("CHIP VALUE (XRP)")
                    .font(.montserrat(10, weight: .bold)).tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
                Spacer()
                if !bets.isEmpty {
                    Button {
                        withAnimation { bets.removeAll(); errorMsg = "" }
                    } label: {
                        Label("Clear", systemImage: "xmark.circle.fill")
                            .font(.xuraMicro).foregroundColor(.xuraError)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 6) {
                TextField("", text: $chipStr,
                          prompt: Text("1.0").foregroundColor(.xuraTextTertiary))
                    .font(.montserrat(13, weight: .bold))
                    .foregroundColor(.xuraGold)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .focused($chipFocused)
                    .frame(width: 56, height: 34)
                    .background(Color.xuraGlassFill)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(chipFocused ? Color.xuraGold : Color.xuraGlassBorder,
                                      lineWidth: 0.8))
                    .onChange(of: chipStr) { _, new in
                        chipStr  = sanitizeBetInput(new)
                        errorMsg = ""
                    }

                ForEach(presets, id: \.self) { c in
                    let lbl    = c < 1 ? String(format: "%.1f", c) : String(Int(c))
                    let active = chipAmount == c
                    Button { chipStr = lbl; chipFocused = false } label: {
                        Text(lbl)
                            .font(.montserrat(11, weight: .bold))
                            .foregroundColor(active ? .xuraBlack : .xuraTextPrimary)
                            .frame(maxWidth: .infinity).frame(height: 34)
                            .background(active ? Color.xuraGold : Color.xuraGlassFill)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.12), value: active)
                }
            }
        }
    }

    // MARK: - Active bets row

    private var betSummaryRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(bets.sorted(by: { $0.key < $1.key }), id: \.key) { code, amount in
                    HStack(spacing: 3) {
                        Text(displayLabel(code))
                            .font(.montserrat(9, weight: .bold))
                            .foregroundColor(.xuraTextPrimary)
                        Text(String(format: "%.1f", amount))
                            .font(.montserrat(9, weight: .bold))
                            .foregroundColor(.xuraGold)
                    }
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Color.xuraGlassFill)
                    .clipShape(Capsule())
                    .onTapGesture {
                        withAnimation { _ = bets.removeValue(forKey: code) }
                    }
                }
            }
        }
    }

    // MARK: - Spin button

    private var spinButton: some View {
        Button { Task { await performSpin() } } label: {
            ZStack {
                if isBetting { ProgressView().tint(.xuraBlack) }
                else {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.2.circlepath")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(canSpin ? .xuraBlack : .xuraTextTertiary)
                        Text(canSpin
                            ? "SPIN  \(String(format: "%.1f XRP", totalBet))"
                            : "SELECT BETS")
                            .font(.xuraCardTitle)
                            .foregroundColor(canSpin ? .xuraBlack : .xuraTextTertiary)
                    }
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canSpin ? Color.xuraGold : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!canSpin || isBetting)
        .animation(.easeInOut(duration: 0.2), value: canSpin)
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
        .padding(.horizontal, 12).padding(.vertical, 5)
        .background((live ? Color.xuraSuccess : Color.xuraWarning).opacity(0.12))
        .clipShape(Capsule())
    }

    // MARK: - Helpers

    private func displayLabel(_ code: String) -> String {
        switch code {
        case "r": return "RED";  case "b": return "BLACK"
        case "e": return "EVEN"; case "o": return "ODD"
        case "l": return "1-18"; case "h": return "19-36"
        case "d1": return "1-12"; case "d2": return "13-24"; case "d3": return "25-36"
        case "c1": return "COL1"; case "c2": return "COL2";  case "c3": return "COL3"
        default: return code.hasPrefix("n") ? "#\(code.dropFirst())" : code
        }
    }

    // MARK: - Spin action

    private func performSpin() async {
        guard let wallet = coordinator.wallet,
              let address = UserPrefs.walletAddress else {
            errorMsg = "Wallet not loaded."
            return
        }

        isBetting   = true
        errorMsg    = ""
        chipFocused = false

        let ref     = UserPrefs.referralCode
        let betsStr = bets.map { "\($0.key)@\(String(format: "%.1f", $0.value))" }
                         .sorted().joined(separator: ",")
        let memo    = "BET:R:\(betsStr):\(ref)"
        let drops   = UInt64(((totalBet * 10).rounded()) * 100_000)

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

            coordinator.push(.flasher(winNumber: nil, isWin: false,
                                      amount: String(format: "%.1f XRP", totalBet)))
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
