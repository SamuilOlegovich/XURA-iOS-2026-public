import SwiftUI

private let redNumbers: Set<Int> = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

// Numbers arranged in roulette order for the grid (1–36)
private let gridNumbers: [[Int]] = [
    [3,  6,  9,  12, 15, 18],
    [21, 24, 27, 30, 33, 36],
    [2,  5,  8,  11, 14, 17],
    [20, 23, 26, 29, 32, 35],
    [1,  4,  7,  10, 13, 16],
    [19, 22, 25, 28, 31, 34]
]

struct NumberGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var selectedNumber: Int? = nil
    @State private var amountStr = ""
    @State private var errorMsg  = ""
    @State private var isBetting = false

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    modeBadge.padding(.top, 16).padding(.bottom, 20)

                    // Number grid
                    numberGrid.padding(.horizontal, 24).padding(.bottom, 8)

                    // Selection feedback
                    selectedLabel.padding(.bottom, 16)

                    // Multiplier
                    Text("WIN  ×36")
                        .font(.montserrat(20, weight: .bold))
                        .foregroundColor(.xuraGold)
                        .padding(.bottom, 20)

                    // Amount input
                    amountSection.padding(.bottom, 8)

                    // Quick chips
                    chipRow.padding(.bottom, 20)

                    // Error
                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro)
                            .foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 12)
                    }

                    // Bet button
                    betButton.padding(.bottom, 40)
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
                Text("GUESS THE NUMBER").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { coordinator.push(.rulesNumber) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraGold)
                }
            }
        }
        .onTapGesture { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
    }

    // MARK: - Number grid

    private var numberGrid: some View {
        VStack(spacing: 5) {
            ForEach(gridNumbers, id: \.first) { row in
                HStack(spacing: 5) {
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
        let fill: Color   = {
            if isSelected { return accent }
            return isRed ? Color(red: 0.65, green: 0.08, blue: 0.12)
                         : Color(white: 0.11)
        }()

        Button { withAnimation(.spring(response: 0.2)) { selectedNumber = n } } label: {
            Text("\(n)")
                .font(.montserrat(13, weight: .bold))
                .foregroundColor(isSelected ? .xuraBlack : .white)
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(fill)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(isSelected ? accent : Color.clear, lineWidth: 1.5))
                .shadow(color: isSelected ? accent.opacity(0.5) : .clear, radius: 6)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }

    // MARK: - Selected label

    private var selectedLabel: some View {
        Group {
            if let n = selectedNumber {
                let isRed = redNumbers.contains(n)
                HStack(spacing: 8) {
                    Circle()
                        .fill(isRed ? Color(red: 0.65, green: 0.08, blue: 0.12) : Color(white: 0.16))
                        .frame(width: 28, height: 28)
                        .overlay(Text("\(n)").font(.montserrat(11, weight: .bold)).foregroundColor(.white))
                    Text("selected  —  \(isRed ? "Red" : "Black")")
                        .font(.xuraMicro)
                        .tracking(1.0)
                        .foregroundColor(.xuraTextTertiary)
                }
            } else {
                Text("Tap a number to select")
                    .font(.xuraMicro)
                    .foregroundColor(.xuraTextTertiary.opacity(0.5))
            }
        }
        .frame(height: 28)
        .animation(.easeInOut(duration: 0.2), value: selectedNumber)
    }

    // MARK: - Amount

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("BET AMOUNT (XRP)")
                .font(.xuraMicro).tracking(1.2)
                .foregroundColor(.xuraTextTertiary)
                .padding(.horizontal, 24)

            TextField("", text: $amountStr,
                      prompt: Text("0.000000").foregroundColor(.xuraTextTertiary))
                .font(.montserrat(22, weight: .semibold))
                .foregroundColor(.white)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .frame(height: 56)
                .xuraActionCard(border: validDrops != nil ? .xuraSuccess : .xuraGlassBorder)
                .padding(.horizontal, 24)
                .onChange(of: amountStr) { _, _ in errorMsg = "" }
        }
    }

    private var chipRow: some View {
        HStack(spacing: 10) {
            ForEach(["0.1", "0.5", "1", "5", "10"], id: \.self) { chip in
                Button { amountStr = chip } label: {
                    Text(chip)
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextPrimary)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(amountStr == chip ? Color.xuraGold.opacity(0.18) : Color.xuraGlassFill)
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(amountStr == chip ? Color.xuraGold : Color.xuraGlassBorder, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.15), value: amountStr)
            }
        }
        .padding(.horizontal, 24)
    }

    private var betButton: some View {
        Button {
            Task { await performBet() }
        } label: {
            ZStack {
                if isBetting {
                    ProgressView().tint(.xuraBlack)
                } else {
                    Text(selectedNumber != nil ? "BET ON  \(selectedNumber!)" : "SELECT A NUMBER")
                        .font(.xuraCardTitle)
                        .foregroundColor(canBet ? .xuraBlack : .xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canBet ? Color.xuraGold : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!canBet || isBetting)
        .padding(.horizontal, 24)
        .animation(.easeInOut(duration: 0.2), value: canBet)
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

    // MARK: - Validation

    private var validDrops: UInt64? {
        guard let d = Double(amountStr), d >= 0.1, d <= 100 else { return nil }
        return UInt64(d * 1_000_000)
    }

    private var canBet: Bool {
        selectedNumber != nil && validDrops != nil && coordinator.wallet != nil
    }

    // MARK: - Actions

    private func performBet() async {
        guard let wallet = coordinator.wallet,
              let drops  = validDrops,
              let number = selectedNumber else { return }

        isBetting = true
        errorMsg  = ""

        let ref      = UserPrefs.referralCode
        let memo     = "BET:N:\(number):\(ref)"
        let memoBytes = Data(memo.utf8)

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
                memoData: memoBytes,
                memoType: Data("text/plain".utf8)
            )
            let blob = try XrplTxSigner.sign(params)
            _ = try await XrplClient.submit(txBlob: blob)

            let display = String(format: "%.6f XRP", Double(drops) / 1_000_000)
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
