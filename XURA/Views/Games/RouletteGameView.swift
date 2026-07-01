import SwiftUI

// MARK: - Data

private let rouletteRed: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

private struct BetType: Identifiable, Hashable {
    let id: String      // bet code for memo
    let label: String
    let color: Color
    let textColor: Color
    func hash(into h: inout Hasher) { h.combine(id) }
}

// Numbers on the table: 3 columns × 12 rows (European layout)
// column 0 = left (1,4,7…34), column 1 = middle (2,5,8…35), column 2 = right (3,6,9…36)
private func tableNumber(row: Int, col: Int) -> Int { col + 1 + row * 3 }  // row 0..11, col 0..2

struct RouletteGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var bets: [String: Double] = [:]    // code → XRP amount
    @State private var chipAmount: Double = 1.0
    @State private var errorMsg  = ""
    @State private var isBetting = false

    private var totalBet: Double { bets.values.reduce(0, +) }
    private var canSpin: Bool {
        !bets.isEmpty && totalBet >= 0.1 && totalBet <= 100 && coordinator.wallet != nil
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                modeBadge.padding(.top, 12).padding(.bottom, 8)

                ScrollView {
                    VStack(spacing: 12) {
                        // Table
                        rouletteTable
                            .padding(.horizontal, 12)

                        // Outside bets
                        outsideBets
                            .padding(.horizontal, 12)

                        // Chip selector
                        chipSelector
                            .padding(.horizontal, 24)

                        // Total + clear
                        totalRow
                            .padding(.horizontal, 24)

                        if !errorMsg.isEmpty {
                            Text(errorMsg)
                                .font(.xuraMicro).foregroundColor(.xuraError)
                                .multilineTextAlignment(.center).padding(.horizontal, 24)
                        }

                        // Spin button
                        Button { Task { await performSpin() } } label: {
                            ZStack {
                                if isBetting { ProgressView().tint(.xuraBlack) }
                                else {
                                    Text(canSpin ? "SPIN  \(String(format: "%.4g XRP", totalBet))" : "SELECT BETS")
                                        .font(.xuraCardTitle)
                                        .foregroundColor(canSpin ? .xuraBlack : .xuraTextTertiary)
                                }
                            }
                            .frame(height: 56).frame(maxWidth: .infinity)
                            .background(canSpin ? Color.xuraGold : Color.xuraGlassFill)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                        .disabled(!canSpin || isBetting)
                        .padding(.horizontal, 24)
                        .animation(.easeInOut(duration: 0.2), value: canSpin)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 4)
                }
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
    }

    // MARK: - Table

    private var rouletteTable: some View {
        VStack(spacing: 2) {
            // Zero — spans full width
            tableCell(code: "n0", label: "0", fill: Color(red: 0.05, green: 0.45, blue: 0.15),
                      textColor: .white, height: 36)

            // Numbers grid: 12 rows × 3 columns
            ForEach(0..<12, id: \.self) { row in
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { col in
                        let n = tableNumber(row: row, col: col)
                        let isRed = rouletteRed.contains(n)
                        tableCell(
                            code: "n\(n)",
                            label: "\(n)",
                            fill: isRed ? Color(red: 0.65, green: 0.08, blue: 0.12) : Color(white: 0.11),
                            textColor: .white,
                            height: 36
                        )
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tableCell(code: String, label: String, fill: Color, textColor: Color, height: CGFloat) -> some View {
        let hasBet = bets[code] != nil
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                if bets[code] != nil {
                    bets.removeValue(forKey: code)
                } else {
                    let newTotal = totalBet + chipAmount
                    guard newTotal <= 100 else { errorMsg = "Max total bet is 100 XRP"; return }
                    errorMsg = ""
                    bets[code] = chipAmount
                }
            }
        } label: {
            ZStack {
                fill
                Text(label)
                    .font(.montserrat(11, weight: .bold))
                    .foregroundColor(textColor)
                if hasBet {
                    Color.xuraGold.opacity(0.30)
                    VStack {
                        HStack {
                            Spacer()
                            Text(betLabel(code))
                                .font(.montserrat(7, weight: .bold))
                                .foregroundColor(.xuraGold)
                                .padding(2)
                        }
                        Spacer()
                    }
                }
            }
            .frame(maxWidth: .infinity).frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .strokeBorder(hasBet ? Color.xuraGold : Color.clear, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Outside bets

    private var outsideBets: some View {
        VStack(spacing: 2) {
            // Dozens
            HStack(spacing: 2) {
                outsideCell(code: "d1", label: "1st 12", color: .xuraIndigo)
                outsideCell(code: "d2", label: "2nd 12", color: .xuraIndigo)
                outsideCell(code: "d3", label: "3rd 12", color: .xuraIndigo)
            }
            // 1-18 / Even / Red / Black / Odd / 19-36
            HStack(spacing: 2) {
                outsideCell(code: "l", label: "1–18",   color: .xuraTextTertiary)
                outsideCell(code: "e", label: "EVEN",   color: Color(white: 0.14))
                outsideCell(code: "r", label: "RED",    color: Color(red: 0.60, green: 0.07, blue: 0.10))
                outsideCell(code: "b", label: "BLACK",  color: Color(white: 0.10))
                outsideCell(code: "o", label: "ODD",    color: Color(white: 0.14))
                outsideCell(code: "h", label: "19–36",  color: .xuraTextTertiary)
            }
            // Columns
            HStack(spacing: 2) {
                outsideCell(code: "c1", label: "COL 1", color: .xuraMagenta)
                outsideCell(code: "c2", label: "COL 2", color: .xuraMagenta)
                outsideCell(code: "c3", label: "COL 3", color: .xuraMagenta)
            }
        }
    }

    @ViewBuilder
    private func outsideCell(code: String, label: String, color: Color) -> some View {
        let hasBet = bets[code] != nil
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                if bets[code] != nil {
                    bets.removeValue(forKey: code)
                } else {
                    let newTotal = totalBet + chipAmount
                    guard newTotal <= 100 else { errorMsg = "Max total bet is 100 XRP"; return }
                    errorMsg = ""
                    bets[code] = chipAmount
                }
            }
        } label: {
            ZStack {
                color
                VStack(spacing: 2) {
                    Text(label)
                        .font(.montserrat(10, weight: .bold))
                        .foregroundColor(.white)
                    if hasBet {
                        Text(betLabel(code))
                            .font(.montserrat(8, weight: .semibold))
                            .foregroundColor(.xuraGold)
                    }
                }
            }
            .frame(maxWidth: .infinity).frame(height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4)
                .strokeBorder(hasBet ? Color.xuraGold : Color.clear, lineWidth: 1.2))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Chip selector

    private let chips: [Double] = [0.1, 0.5, 1, 5, 10, 25]

    private var chipSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CHIP VALUE")
                .font(.montserrat(10, weight: .bold))
                .tracking(1.4)
                .foregroundColor(.xuraTextTertiary)

            HStack(spacing: 8) {
                ForEach(chips, id: \.self) { c in
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) { chipAmount = c }
                    } label: {
                        Text(c < 1 ? String(c) : String(Int(c)))
                            .font(.montserrat(12, weight: .bold))
                            .foregroundColor(chipAmount == c ? .xuraBlack : .xuraTextPrimary)
                            .frame(maxWidth: .infinity).frame(height: 36)
                            .background(chipAmount == c ? Color.xuraGold : Color.xuraGlassFill)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.15), value: chipAmount)
                }
            }
        }
    }

    // MARK: - Total row

    private var totalRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("TOTAL BET")
                    .font(.montserrat(10, weight: .bold)).tracking(1.4)
                    .foregroundColor(.xuraTextTertiary)
                Text(String(format: "%.4g XRP", totalBet))
                    .font(.montserrat(18, weight: .bold))
                    .foregroundColor(totalBet > 0 ? .xuraGold : .xuraTextTertiary)
            }
            Spacer()
            if !bets.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { bets.removeAll(); errorMsg = "" }
                } label: {
                    Label("Clear", systemImage: "xmark.circle.fill")
                        .font(.xuraMicro)
                        .foregroundColor(.xuraPink)
                }
                .buttonStyle(.plain)
            }
        }
    }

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
        guard let amount = bets[code] else { return "" }
        return String(format: "%.4g", amount)
    }

    // MARK: - Bet submission

    private func performSpin() async {
        guard let wallet = coordinator.wallet,
              let address = UserPrefs.walletAddress else {
            errorMsg = "Wallet not loaded."
            return
        }
        guard !bets.isEmpty else { return }

        isBetting = true
        errorMsg  = ""

        // Build memo: BET:R:n17@1.5,r@2.0:0
        let ref      = UserPrefs.referralCode
        let betsStr  = bets.map { "\($0.key)@\(String(format: "%.4g", $0.value))" }.sorted().joined(separator: ",")
        let memo     = "BET:R:\(betsStr):\(ref)"
        let drops    = UInt64((totalBet * 1_000_000).rounded())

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

            let display = String(format: "%.4g XRP", totalBet)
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
