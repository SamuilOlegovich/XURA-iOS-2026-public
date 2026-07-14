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

    @State private var showWheel:     Bool   = false
    @State private var wheelNum:      Int?   = nil
    @State private var spinID:        Int    = 0
    @State private var pendingWon:    Bool   = false
    @State private var pendingDisplay: String = ""
    @State private var liveWaitTask:       Task<Void, Never>? = nil
    @State private var showPasswordConfirm = false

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
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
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
                Button { UiSoundPlayer.shared.play(.tap); coordinator.push(.rulesNumber) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraCyan)
                }
            }
        }
        .overlay {
            if showWheel {
                wheelOverlay
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .onTapGesture { amountFocused = false }
        .onAppear { Task { await loadBalance() } }
    }

    private var canSkip: Bool {
        UserPrefs.isLiveMode ? wheelNum == nil : true
    }

    private var wheelOverlay: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                RouletteWheelSpinner(targetNumber: wheelNum) { _ in
                    withAnimation(.easeOut(duration: 0.3)) { showWheel = false }
                    if pendingWon {
                        coordinator.push(.win(message: pendingDisplay))
                    } else {
                        coordinator.push(.lost(message: ""))
                    }
                }
                .id(spinID)
                .aspectRatio(1, contentMode: .fit)
                .padding(.horizontal, 24)
                Spacer()
                Text(UserPrefs.isLiveMode && wheelNum == nil
                     ? "Waiting for server result..."
                     : "Result is being calculated...")
                    .font(.xuraMicro)
                    .foregroundColor(.xuraTextTertiary)
                    .padding(.bottom, 16)
                skipButton
                    .padding(.bottom, 48)
                    .opacity(canSkip ? 1 : 0)
                    .allowsHitTesting(canSkip)
            }
        }
    }

    private var skipButton: some View {
        Button {
            UiSoundPlayer.shared.play(.skip)
            withAnimation(.easeOut(duration: 0.25)) { showWheel = false }
            if UserPrefs.isLiveMode {
                liveWaitTask?.cancel()
                coordinator.startLiveBackgroundWait()
            } else {
                let won = pendingWon; let display = pendingDisplay; let num = wheelNum
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(2))
                    coordinator.pendingGameResult = PendingGameResult(isWin: won, message: display, resultNumber: num)
                }
            }
        } label: {
            Text("SKIP")
                .font(.montserrat(13, weight: .semibold))
                .foregroundColor(.xuraTextTertiary)
                .padding(.horizontal, 32)
                .padding(.vertical, 12)
                .background(Color.xuraGlassFill)
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.xuraGlassBorder, lineWidth: 0.5))
        }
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

        Button { HapticManager.tap(); UiSoundPlayer.shared.play(.select); withAnimation(.spring(response: 0.2)) { selectedNumber = n; amountFocused = false } } label: {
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
                Button { HapticManager.tap(); UiSoundPlayer.shared.play(.select); amountStr = chip; amountFocused = false } label: {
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
        Button { tapBet() } label: {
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
        .sheet(isPresented: $showPasswordConfirm) {
            PasswordConfirmSheet(
                title: "CONFIRM BET",
                message: "Enter password to place bet"
            ) {
                showPasswordConfirm = false
                Task { await performBet() }
            } onCancel: {
                showPasswordConfirm = false
            }
            .presentationDetents([.height(440)])
            .presentationDragIndicator(.visible)
        }
    }

    private func tapBet() {
        HapticManager.spin()
        UiSoundPlayer.shared.play(.spin)
        if UserPrefs.isLiveMode && UserPrefs.confirmBetGame {
            showPasswordConfirm = true
        } else {
            Task { await performBet() }
        }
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

        // TRIAL mode: result known locally, spin to that number
        if !UserPrefs.isLiveMode {
            let result = Int.random(in: 0...36)
            let won    = result == number
            let amount = roundedAmount
            UserPrefs.trialBalance -= amount
            if won { UserPrefs.trialBalance += amount * 36 }
            gameBalance    = Decimal(UserPrefs.trialBalance)
            pendingWon     = won
            pendingDisplay = String(format: "%.1f XRP", amount)
            wheelNum = result
            spinID  += 1
            isBetting = false
            withAnimation(.easeIn(duration: 0.25)) { showWheel = true }
            return
        }

        // LIVE mode: submit transaction, show idle wheel, wait for WebSocket result
        guard let wallet = coordinator.wallet else {
            errorMsg = "Wallet not loaded."
            isBetting = false
            return
        }

        let xrp    = roundedAmount
        let xrpFmt = xrp.truncatingRemainder(dividingBy: 1) == 0
                         ? "\(Int(xrp))"
                         : String(format: "%.1f", xrp)
        let ref  = UserPrefs.referralCode
        let memo = "RLT:n\(number)@\(xrpFmt):\(ref)"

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

            wheelNum = nil
            spinID  += 1
            withAnimation(.easeIn(duration: 0.25)) { showWheel = true }

            liveWaitTask = Task { @MainActor in
                do {
                    let event = try await XrplWebSocket.shared.waitForPayment(
                        timeout: TimeInterval(UserPrefs.betTimeout)
                    )
                    if let r = parseLiveResult(event) {
                        pendingWon     = r.isWin
                        pendingDisplay = r.message
                        wheelNum       = r.number
                    } else {
                        withAnimation { showWheel = false }
                        errorMsg = "Could not parse server response"
                    }
                } catch {
                    if !(error is CancellationError) {
                        withAnimation { showWheel = false }
                        errorMsg = "Connection lost"
                    }
                }
            }
        } catch {
            errorMsg = error.localizedDescription
        }

        isBetting = false
    }

    // MARK: - LIVE result parsing

    private func parseLiveResult(_ event: [String: Any]) -> (number: Int, isWin: Bool, message: String)? {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased()
        else { return nil }

        let meta   = event["meta"] as? [String: Any]
        let drops  = (meta?["delivered_amount"] as? String).flatMap(UInt64.init) ?? 0
        let xrpStr = String(format: "+%.6f XRP", Double(drops) / 1_000_000)

        let parts  = text.components(separatedBy: ":")
        var number = 0
        var won    = false

        if text.hasPrefix("RLT:"), parts.count >= 3 {
            number = Int(parts[1]) ?? 0
            won    = parts[2] == "WIN"
        } else {
            let cmd = parts[0]
            number  = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
            won     = cmd == "WIN" || cmd == "JKPT" || cmd == "LOTO"
        }

        return (number: number, isWin: won, message: won ? xrpStr : "")
    }
}

#Preview {
    NavigationStack {
        NumberGameView()
            .environment(AppCoordinator())
    }
}
