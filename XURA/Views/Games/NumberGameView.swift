import SwiftUI

private let redNumbers: Set<Int> = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

// Roulette order grid: 6 rows × 6 cols
private let gridNumbers: [[Int]] = [
    [ 3,  6,  9, 12, 15, 18],
    [21, 24, 27, 30, 33, 36],
    [ 2,  5,  8, 11, 14, 17],
    [20, 23, 26, 29, 32, 35],
    [ 1,  4,  7, 10, 13, 16],
    [19, 22, 25, 28, 31, 34]
]

struct NumberGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var selectedNumber: Int? = nil
    @State private var amountStr    = ""
    @State private var errorMsg     = ""
    @State private var isBetting    = false
    @State private var gameBalance: Decimal? = nil
    @FocusState private var amountFocused: Bool

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                GameBalanceBadge(balance: gameBalance, accent: .xuraCyan)
                    .padding(.top, 8)
                    .padding(.bottom, 4)

                // Multiplier + selection hint
                HStack(spacing: 12) {
                    Text("WIN  ×36")
                        .font(.montserrat(18, weight: .bold))
                        .foregroundColor(.xuraCyan)
                    Spacer()
                    selectedLabel
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 8)

                // Number grid (fixed height, no scroll — fits on all iPhones)
                numberGrid
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)

                Spacer(minLength: 4)

                // ── Bottom: amount + chips + bet button ─────────────────────
                VStack(spacing: 10) {
                    amountSection
                    chipRow
                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro).foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                    }
                    betButton
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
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
                VStack(spacing: 2) {
                    Text("GUESS THE NUMBER").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadgeInline
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { coordinator.push(.rulesNumber) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraCyan)
                }
            }
        }
        .onTapGesture { amountFocused = false }
        .onAppear { Task { await loadBalance() } }
    }

    private func loadBalance() async {
        if !UserPrefs.isLiveMode {
            gameBalance = Decimal(UserPrefs.trialBalance)
            return
        }
        guard let address = UserPrefs.walletAddress else { return }
        do {
            gameBalance = try await XrplClient.fetchBalance(address: address)
        } catch XrplError.accountNotFound { gameBalance = 0
        } catch {}
    }

    // MARK: - Grid

    private var numberGrid: some View {
        VStack(spacing: 4) {
            ForEach(gridNumbers, id: \.first) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { n in
                        numberCell(n)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func numberCell(_ n: Int) -> some View {
        let isRed      = redNumbers.contains(n)
        let isSelected = selectedNumber == n
        let accent: Color = isRed ? .xuraPink : .xuraCyan

        Button { withAnimation(.spring(response: 0.2)) { selectedNumber = n; amountFocused = false } } label: {
            Text("\(n)")
                .font(.montserrat(12, weight: .bold))
                .foregroundColor(isSelected ? .xuraBlack : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(isSelected ? accent
                    : (isRed ? Color(red: 0.65, green: 0.08, blue: 0.12) : Color(white: 0.11)))
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(isSelected ? accent : Color.clear, lineWidth: 1.5))
                .shadow(color: isSelected ? accent.opacity(0.5) : .clear, radius: 5)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: isSelected)
    }

    // MARK: - Selected label

    private var selectedLabel: some View {
        Group {
            if let n = selectedNumber {
                let isRed = redNumbers.contains(n)
                HStack(spacing: 6) {
                    Circle()
                        .fill(isRed ? Color(red: 0.65, green: 0.08, blue: 0.12) : Color(white: 0.16))
                        .frame(width: 22, height: 22)
                        .overlay(Text("\(n)").font(.montserrat(9, weight: .bold)).foregroundColor(.white))
                    Text(isRed ? "Red" : "Black")
                        .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                }
            } else {
                Text("tap a number")
                    .font(.xuraMicro).foregroundColor(.xuraTextTertiary.opacity(0.5))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: selectedNumber)
    }

    // MARK: - Amount

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("BET AMOUNT (XRP)")
                .font(.xuraMicro).tracking(1.2)
                .foregroundColor(.xuraTextTertiary)

            TextField("", text: $amountStr,
                      prompt: Text("0.0").foregroundColor(.xuraTextTertiary))
                .font(.montserrat(22, weight: .semibold))
                .foregroundColor(.white)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .focused($amountFocused)
                .padding(.horizontal, 16)
                .frame(height: 52)
                .xuraActionCard(border: validDrops != nil ? .xuraCyan : .xuraGlassBorder)
                .onChange(of: amountStr) { _, new in
                    amountStr = sanitizeBetInput(new)
                    errorMsg  = ""
                }
        }
    }

    private var chipRow: some View {
        HStack(spacing: 8) {
            ForEach(["0.1", "0.5", "1.0", "2.0", "5.0"], id: \.self) { chip in
                Button { amountStr = chip; amountFocused = false } label: {
                    Text(chip)
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextPrimary)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(roundedAmount == Double(chip) ? Color.xuraCyan.opacity(0.20) : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(roundedAmount == Double(chip) ? Color.xuraCyan : Color.xuraGlassBorder, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.15), value: amountStr)
            }
        }
    }

    private var betButton: some View {
        Button { Task { await performBet() } } label: {
            ZStack {
                if isBetting { ProgressView().tint(.xuraBlack) }
                else {
                    Text(selectedNumber != nil ? "BET ON  №\(selectedNumber!)" : "SELECT A NUMBER")
                        .font(.xuraCardTitle)
                        .foregroundColor(canBet ? .xuraBlack : .xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canBet ? Color.xuraCyan : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!canBet || isBetting)
        .animation(.easeInOut(duration: 0.2), value: canBet)
    }

    private var modeBadgeInline: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 4) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 5, height: 5)
            Text(live ? "LIVE" : "TRIAL")
                .font(.montserrat(9, weight: .bold)).tracking(0.8)
                .foregroundColor(live ? .xuraSuccess : .xuraWarning)
        }
    }

    // MARK: - Validation (rounds to 0.1 XRP)

    private var roundedAmount: Double { parseBetAmount(amountStr) }

    private var validDrops: UInt64? {
        let r = roundedAmount
        guard r >= 0.1, r <= 100 else { return nil }
        return UInt64(r * 1_000_000)
    }

    private var canBet: Bool {
        guard selectedNumber != nil, validDrops != nil else { return false }
        return UserPrefs.isLiveMode ? coordinator.wallet != nil : true
    }

    // MARK: - Bet

    private func performBet() async {
        guard let drops  = validDrops,
              let number = selectedNumber else { return }

        isBetting     = true
        errorMsg      = ""
        amountFocused = false

        // TRIAL mode: local result, no transaction
        if !UserPrefs.isLiveMode {
            let result = Int.random(in: 0...36)
            let won    = result == number
            let amount = roundedAmount
            UserPrefs.trialBalance -= amount
            if won { UserPrefs.trialBalance += amount * 36 }
            gameBalance = Decimal(UserPrefs.trialBalance)
            let display = String(format: "%.1f XRP", amount)
            isBetting = false
            coordinator.push(.flasher(winNumber: result, isWin: won, amount: display))
            return
        }

        guard let wallet = coordinator.wallet else {
            errorMsg = "Wallet not loaded."
            isBetting = false
            return
        }

        let ref  = UserPrefs.referralCode
        let memo = "BET:N:\(number):\(ref)"

        do {
            guard let address = UserPrefs.walletAddress else { throw XrplError.accountNotFound }
            try await XrplWebSocket.shared.connect(subscribeAccount: address)

            async let infoTask   = XrplClient.fetchAccountInfo(address: wallet.address)
            async let feeTask    = XrplClient.fetchFee()
            async let ledgerTask = XrplClient.fetchCurrentLedgerIndex()
            let (info, fee, ledger) = try await (infoTask, feeTask, ledgerTask)

            let params = XrplTxSigner.PaymentParams(
                wallet: wallet,
                destination: NetworkConfig.serverNumber,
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

            let display = String(format: "%.1f XRP", roundedAmount)
            coordinator.push(.flasher(winNumber: nil, isWin: false, amount: display))
        } catch {
            errorMsg = error.localizedDescription
        }

        isBetting = false
    }
}

#Preview {
    NavigationStack {
        NumberGameView()
            .environment(AppCoordinator())
    }
}
