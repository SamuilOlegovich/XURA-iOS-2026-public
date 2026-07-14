import SwiftUI

struct ColorGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var selectedColor: BetColor? = nil
    @State private var amountStr    = ""
    @State private var errorMsg     = ""
    @State private var isBetting    = false
    @State private var gameBalance: Decimal? = nil
    @FocusState private var amountFocused: Bool

    @State private var showWheel      = false
    @State private var wheelNum:     Int? = nil
    @State private var spinID        = 0
    @State private var pendingWon    = false
    @State private var pendingDisplay = ""
    @State private var liveWaitTask:       Task<Void, Never>? = nil
    @State private var showPasswordConfirm = false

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
        .overlay {
            if showWheel {
                wheelOverlay
                    .transition(.opacity)
                    .zIndex(10)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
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
                Button { UiSoundPlayer.shared.play(.tap); coordinator.push(.rulesColor) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraPink)
                }
            }
        }
        .onTapGesture { amountFocused = false }
        .onAppear { Task { await loadBalance() } }
    }

    // Skip available in TRIAL always; in LIVE only while still waiting for server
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
                // Cancel game-view wait; coordinator picks it up in background
                liveWaitTask?.cancel()
                coordinator.startLiveBackgroundWait()
            } else {
                // TRIAL: result already known, show overlay after brief delay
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

    // MARK: - Color buttons

    @ViewBuilder
    private func colorButton(_ c: BetColor) -> some View {
        let isSelected = selectedColor == c
        Button { HapticManager.bet(); UiSoundPlayer.shared.play(.select); withAnimation(.spring(response: 0.25)) { selectedColor = c } } label: {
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
                Button { HapticManager.tap(); UiSoundPlayer.shared.play(.select); amountStr = chip; amountFocused = false } label: {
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
        Button { tapBet() } label: {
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

        // TRIAL mode: result known locally, spin to that number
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
            gameBalance    = Decimal(UserPrefs.trialBalance)
            pendingWon     = won
            pendingDisplay = String(format: "%.1f XRP", amount)
            wheelNum = resultNum   // spinner knows target upfront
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

        let colorCode = color == .red ? "r" : "b"
        let xrp       = roundedAmount
        let xrpFmt    = xrp.truncatingRemainder(dividingBy: 1) == 0
                            ? "\(Int(xrp))"
                            : String(format: "%.1f", xrp)
        let ref  = UserPrefs.referralCode
        let memo = "RLT:\(colorCode)@\(xrpFmt):\(ref)"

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

            // Transaction sent — show idle-spinning wheel while waiting for server
            wheelNum = nil   // idle spin until server responds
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
                        wheelNum       = r.number   // triggers landFrom() in spinner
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
            // Server format: RLT:{number}:WIN or RLT:{number}:LOSE
            number = Int(parts[1]) ?? 0
            won    = parts[2] == "WIN"
        } else {
            // Legacy format: WIN:{number} / LOSE:{number}
            let cmd = parts[0]
            number  = parts.count > 1 ? (Int(parts[1]) ?? 0) : 0
            won     = cmd == "WIN" || cmd == "JKPT" || cmd == "LOTO"
        }

        return (number: number, isWin: won, message: won ? xrpStr : "")
    }
}

#Preview {
    NavigationStack {
        ColorGameView()
            .environment(AppCoordinator())
    }
}
