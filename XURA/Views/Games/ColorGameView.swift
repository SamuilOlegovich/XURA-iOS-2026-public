import SwiftUI

struct ColorGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var selectedColor: BetColor? = nil
    @State private var amountStr    = ""
    @State private var errorMsg     = ""
    @State private var isBetting    = false
    @State private var gameBalance: Decimal? = nil
    @FocusState private var amountFocused: Bool

    private enum BetColor: String {
        case red = "RED"
        case blk = "BLK"
        var label: String { self == .red ? "RED" : "BLACK" }
        var primary: Color { self == .red ? Color(red: 0.85, green: 0.10, blue: 0.15) : Color(white: 0.16) }
        var border:  Color { self == .red ? .xuraPink : .xuraCyan }
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                GameBalanceBadge(balance: gameBalance, accent: .xuraPink)
                    .padding(.top, 8)

                Spacer()

                // Multiplier + color selection (centered on screen)
                Text("WIN  ×2")
                    .font(.montserrat(22, weight: .bold))
                    .foregroundColor(.xuraPink)
                    .padding(.bottom, 20)

                HStack(spacing: 16) {
                    colorButton(.red)
                    colorButton(.blk)
                }
                .padding(.horizontal, 24)

                Spacer()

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
                    Image(systemName: "chevron.left").foregroundColor(.xuraPink)
                }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("GUESS THE COLOR").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadgeInline
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { coordinator.push(.rulesColor) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraPink)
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

    // MARK: - Color buttons

    @ViewBuilder
    private func colorButton(_ c: BetColor) -> some View {
        let isSelected = selectedColor == c
        Button { withAnimation(.spring(response: 0.25)) { selectedColor = c } } label: {
            VStack(spacing: 12) {
                Circle()
                    .fill(c.primary)
                    .frame(width: 64, height: 64)
                    .overlay(Circle().strokeBorder(isSelected ? c.border : Color.clear, lineWidth: 3))
                    .shadow(color: isSelected ? c.border.opacity(0.6) : .clear, radius: 12)

                Text(c.label)
                    .font(.montserrat(15, weight: .bold))
                    .tracking(1.5)
                    .foregroundColor(isSelected ? c.border : .xuraTextTertiary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 120)
            .background(isSelected ? c.border.opacity(0.08) : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20)
                .strokeBorder(isSelected ? c.border : .xuraGlassBorder, lineWidth: isSelected ? 1.5 : 0.5))
        }
        .buttonStyle(.plain)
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
                .xuraActionCard(border: validDrops != nil ? .xuraPink : .xuraGlassBorder)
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
                        .background(roundedAmount == Double(chip) ? Color.xuraPink.opacity(0.20) : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(roundedAmount == Double(chip) ? Color.xuraPink : Color.xuraGlassBorder, lineWidth: 0.8))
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
                    Text(selectedColor != nil ? "BET — \(selectedColor!.label)" : "SELECT A COLOR")
                        .font(.xuraCardTitle)
                        .foregroundColor(canBet ? .xuraBlack : .xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canBet ? Color.xuraPink : Color.xuraGlassFill)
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
        guard selectedColor != nil, validDrops != nil else { return false }
        return UserPrefs.isLiveMode ? coordinator.wallet != nil : true
    }

    // MARK: - Bet

    private func performBet() async {
        guard let drops  = validDrops,
              let color  = selectedColor else { return }

        isBetting     = true
        errorMsg      = ""
        amountFocused = false

        // TRIAL mode: local result, no transaction
        if !UserPrefs.isLiveMode {
            let resultNum = Int.random(in: 0...36)
            let isRed     = rouletteRedNums.contains(resultNum)
            let won: Bool
            switch color {
            case .red: won = isRed
            case .blk: won = !isRed && resultNum != 0
            }
            let amount = roundedAmount
            UserPrefs.trialBalance -= amount
            if won { UserPrefs.trialBalance += amount * 2 }
            gameBalance = Decimal(UserPrefs.trialBalance)
            let display = String(format: "%.1f XRP", amount)
            isBetting = false
            coordinator.push(.flasher(winNumber: resultNum, isWin: won, amount: display))
            return
        }

        guard let wallet = coordinator.wallet else {
            errorMsg = "Wallet not loaded."
            isBetting = false
            return
        }

        let ref  = UserPrefs.referralCode
        let memo = "BET:\(color.rawValue):\(ref)"

        do {
            guard let address = UserPrefs.walletAddress else { throw XrplError.accountNotFound }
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
        ColorGameView()
            .environment(AppCoordinator())
    }
}
