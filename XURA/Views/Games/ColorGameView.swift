import SwiftUI

struct ColorGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var selectedColor: BetColor? = nil
    @State private var amountStr = ""
    @State private var errorMsg  = ""
    @State private var isBetting = false

    private enum BetColor: String {
        case red = "RED"
        case blk = "BLK"
        var label: String { self == .red ? "RED" : "BLACK" }
        var icon:  String { self == .red ? "circle.fill" : "circle.fill" }
        var primary: Color  { self == .red ? Color(red: 0.85, green: 0.10, blue: 0.15) : Color(white: 0.16) }
        var border:  Color  { self == .red ? .xuraPink : .xuraCyan }
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    modeBadge.padding(.top, 16).padding(.bottom, 24)

                    // Color picker
                    HStack(spacing: 16) {
                        colorButton(.red)
                        colorButton(.blk)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)

                    // Multiplier
                    Text("WIN  ×2")
                        .font(.montserrat(20, weight: .bold))
                        .foregroundColor(.xuraGold)
                        .padding(.bottom, 24)

                    // Amount
                    amountSection
                        .padding(.bottom, 8)

                    // Quick chips
                    chipRow
                        .padding(.bottom, 24)

                    // Error
                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro)
                            .foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 16)
                    }

                    // Bet button
                    Button {
                        Task { await performBet() }
                    } label: {
                        ZStack {
                            if isBetting {
                                ProgressView().tint(.xuraBlack)
                            } else {
                                Text("PLACE BET\(selectedColor != nil ? " — \(selectedColor!.label)" : "")")
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraBlack)
                            }
                        }
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(canBet ? (selectedColor == .red ? Color.xuraPink : Color.xuraCyan)
                                           : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .disabled(!canBet || isBetting)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.2), value: canBet)
                    .padding(.bottom, 40)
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
                Text("GUESS THE COLOR").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { coordinator.push(.rulesColor) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraGold)
                }
            }
        }
        .onTapGesture { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
    }

    // MARK: - Subviews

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

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("BET AMOUNT (XRP)")
                .font(.xuraMicro)
                .tracking(1.2)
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
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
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

    private var modeBadge: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 6) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 8, height: 8)
            Text(live ? "LIVE MODE" : "TRIAL MODE")
                .font(.montserrat(11, weight: .bold))
                .tracking(1.2)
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
        selectedColor != nil && validDrops != nil && coordinator.wallet != nil
    }

    // MARK: - Actions

    private func performBet() async {
        guard let wallet = coordinator.wallet,
              let drops  = validDrops,
              let color  = selectedColor else { return }

        isBetting = true
        errorMsg  = ""

        let ref    = UserPrefs.referralCode
        let memo   = "BET:\(color.rawValue):\(ref)"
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
                destination: NetworkConfig.serverColorRoulette,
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
        ColorGameView()
            .environment(AppCoordinator())
    }
}
