import SwiftUI

// MARK: - Layout constants

private let rouletteRed: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

private let cellRed   = Color(red: 0.76, green: 0.07, blue: 0.12)   // bright roulette red
private let cellBlack = Color(red: 0.07, green: 0.03, blue: 0.03)   // near-black, no blue tint
private let cellGreen = Color(red: 0.04, green: 0.44, blue: 0.16)   // zero green

private let cellH:   CGFloat = 44    // number cell height
private let cellGap: CGFloat = 2     // gap between cells
private let sideW:   CGFloat = 36    // dozen / column-bet column width
private let groupH:  CGFloat = 4 * 44 + 3 * 2   // 182 – spans 4 rows

// MARK: - View

struct RouletteGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var bets: [String: Double] = [:]
    @State private var chipStr   = ""
    @State private var errorMsg  = ""
    @State private var isBetting = false
    @FocusState private var chipFocused: Bool

    // Wheel overlay
    @State private var showWheel:      Bool   = false
    @State private var wheelNum:       Int?   = nil
    @State private var spinID:         Int    = 0
    @State private var pendingWon:     Bool   = false
    @State private var pendingDisplay: String = ""
    @State private var liveWaitTask:       Task<Void, Never>? = nil
    @State private var gameBalance:        Decimal? = nil
    @State private var showPasswordConfirm = false

    private var chipAmount: Double { parseBetAmount(chipStr) }
    private var totalBet: Double { bets.values.reduce(0, +) }
    private var chipValid: Bool { chipAmount >= 0.1 && chipAmount <= 100 }
    private var canSpin: Bool {
        guard !bets.isEmpty && chipValid && totalBet >= 0.1 && totalBet <= 100 else { return false }
        return UserPrefs.isLiveMode ? coordinator.wallet != nil : true
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 0) {
                    GameBalanceBadge(balance: gameBalance, accent: .xuraGold)
                        .padding(.bottom, 4)

                    Text("Set chip · tap cells to place bets")
                        .font(.montserrat(10, weight: .semibold))
                        .foregroundColor(.xuraTextTertiary)
                        .padding(.bottom, 8)

                    tableLayout.padding(.horizontal, 6)

                    outsideBetsRow
                        .padding(.horizontal, 6)
                        .padding(.top, cellGap)
                        .padding(.bottom, 16)

                    Divider().background(Color.xuraGlassBorder)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 12)

                    amountSection
                        .padding(.horizontal, 24)

                    chipRow
                        .padding(.horizontal, 24)
                        .padding(.top, 10)

                    if !bets.isEmpty {
                        betSummaryRow
                            .padding(.horizontal, 24)
                            .padding(.top, 10)
                    }

                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro).foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .padding(.top, 4)
                    }

                    spinButton
                        .padding(.horizontal, 24)
                        .padding(.top, 10)
                        .padding(.bottom, 32)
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
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraGold)
                }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("ROULETTE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadgeInline
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.push(.rulesRoulette) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraGold)
                }
            }
        }
        .onTapGesture { chipFocused = false }
        .onAppear {
            #if DEBUG
            if coordinator.debugShowRouletteWheel {
                coordinator.debugShowRouletteWheel = false
                showWheel = true   // wheelNum stays nil → idle spin for screenshot
            }
            #endif
            Task { await loadBalance() }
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
            betCell(code: "n0", label: "0", fill: cellGreen)
                .frame(height: cellH).frame(maxWidth: .infinity)

            // ── Number rows + side panels ──────────────────────────────────────
            HStack(alignment: .top, spacing: cellGap) {

                // Left: dozen bets
                VStack(spacing: cellGap) {
                    sideCell(code: "d1", label: "1–12",
                             fill: Color(red: 0.12, green: 0.06, blue: 0.22))
                    sideCell(code: "d2", label: "13–24",
                             fill: Color(red: 0.12, green: 0.06, blue: 0.22))
                    sideCell(code: "d3", label: "25–36",
                             fill: Color(red: 0.12, green: 0.06, blue: 0.22))
                }

                // Centre: numbers 1–36 in 12 rows × 3 cols
                VStack(spacing: cellGap) {
                    ForEach(0..<12, id: \.self) { row in
                        HStack(spacing: cellGap) {
                            ForEach(1..<4, id: \.self) { col in
                                let n = row * 3 + col
                                betCell(
                                    code: "n\(n)", label: "\(n)",
                                    fill: rouletteRed.contains(n) ? cellRed : cellBlack
                                )
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: cellH)
                    }
                }

                // Right: column bets — label shows which column + payout
                VStack(spacing: cellGap) {
                    sideCell(code: "c3", label: "Col 3  2:1",
                             fill: Color(red: 0.04, green: 0.16, blue: 0.30))
                    sideCell(code: "c2", label: "Col 2  2:1",
                             fill: Color(red: 0.04, green: 0.16, blue: 0.30))
                    sideCell(code: "c1", label: "Col 1  2:1",
                             fill: Color(red: 0.04, green: 0.16, blue: 0.30))
                }
            }
        }
    }

    // MARK: - Outside bets (full table width — same as zero)

    private var outsideBetsRow: some View {
        HStack(spacing: cellGap) {
            outCell(code: "l", label: "1-18",  fill: Color(white: 0.14))
            outCell(code: "e", label: "EVEN",   fill: Color(white: 0.10))
            outCell(code: "r", label: "●",      fill: cellRed,   fontSize: 16)
            outCell(code: "b", label: "●",      fill: cellBlack, fontSize: 16)
            outCell(code: "o", label: "ODD",   fill: Color(white: 0.10))
            outCell(code: "h", label: "19-36", fill: Color(white: 0.14))
        }
    }

    // MARK: - Cell builders

    /// Gold chip badge shown in top-right corner of an active cell
    @ViewBuilder
    private func chipBadge(_ amount: Double) -> some View {
        let text = amount == floor(amount) ? String(Int(amount)) : String(format: "%.1f", amount)
        ZStack {
            Circle().fill(Color.xuraGold)
            Text(text)
                .font(.system(size: 6.5, weight: .black, design: .rounded))
                .foregroundColor(.black)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(2)
        }
        .frame(width: 18, height: 18)
    }

    /// Standard number / zero cell (fills available width)
    @ViewBuilder
    private func betCell(code: String, label: String, fill: Color) -> some View {
        let active = bets[code] != nil
        Button { toggle(code) } label: {
            ZStack {
                fill
                Text(label)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.xuraGold)
            }
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.10),
                                  lineWidth: active ? 2.0 : 0.5)
            )
            .shadow(color: active ? Color.xuraGold.opacity(0.45) : .clear, radius: 5)
            .overlay(alignment: .topTrailing) {
                if active, let v = bets[code] { chipBadge(v).padding(.top, 3).padding(.trailing, 3) }
            }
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
                Text(label)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: groupH - 8)
                    .rotationEffect(.degrees(-90))
                    .frame(width: sideW - 4)
            }
            .frame(width: sideW, height: groupH)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.14),
                                  lineWidth: active ? 2.0 : 0.4)
            )
            .shadow(color: active ? Color.xuraGold.opacity(0.45) : .clear, radius: 5)
            .overlay(alignment: .topTrailing) {
                if active, let v = bets[code] { chipBadge(v).padding(.top, 3).padding(.trailing, 3) }
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: active)
    }

    /// Outside bet cell (fills horizontal space, fixed height 38)
    @ViewBuilder
    private func outCell(code: String, label: String, fill: Color, fontSize: CGFloat = 8) -> some View {
        let active = bets[code] != nil
        Button { toggle(code) } label: {
            ZStack {
                fill
                Text(label)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundColor(.white)
            }
            .frame(maxWidth: .infinity).frame(height: 38)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(active ? Color.xuraGold : Color.white.opacity(0.14),
                                  lineWidth: active ? 2.0 : 0.4)
            )
            .shadow(color: active ? Color.xuraGold.opacity(0.45) : .clear, radius: 5)
            .overlay(alignment: .topTrailing) {
                if active, let v = bets[code] { chipBadge(v).padding(.top, 3).padding(.trailing, 3) }
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.12), value: active)
    }

    // MARK: - Toggle bet helper

    private func toggle(_ code: String) {
        chipFocused = false
        withAnimation(.easeInOut(duration: 0.12)) {
            if bets[code] != nil {
                HapticManager.tap()
                UiSoundPlayer.shared.play(.tap)
                _ = bets.removeValue(forKey: code)
            } else {
                guard chipAmount >= 0.1 else { errorMsg = "Set chip ≥ 0.1 XRP"; return }
                guard totalBet + chipAmount <= 100 else { errorMsg = "Max total 100 XRP"; return }
                errorMsg = ""
                bets[code] = chipAmount
                HapticManager.bet()
                UiSoundPlayer.shared.play(.bet)
            }
        }
    }

    // MARK: - Amount section (matches NumberGame / ColorGame)

    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("BET AMOUNT (XRP)")
                    .font(.xuraMicro).tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
                Spacer()
                if !bets.isEmpty {
                    Button {
                        withAnimation { bets.removeAll(); errorMsg = "" }
                    } label: {
                        Label("Clear bets", systemImage: "xmark.circle.fill")
                            .font(.xuraMicro).foregroundColor(.xuraError)
                    }
                    .buttonStyle(.plain)
                }
            }

            TextField("", text: $chipStr,
                      prompt: Text("0.0").foregroundColor(.xuraTextTertiary))
                .font(.montserrat(22, weight: .semibold))
                .foregroundColor(.white)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .focused($chipFocused)
                .padding(.horizontal, 16)
                .frame(height: 52)
                .xuraActionCard(border: chipValid ? .xuraGold : .xuraGlassBorder)
                .onChange(of: chipStr) { _, new in
                    chipStr  = sanitizeBetInput(new)
                    errorMsg = ""
                }
        }
    }

    private var chipRow: some View {
        HStack(spacing: 8) {
            ForEach(["0.1", "0.5", "1.0", "2.0", "5.0"], id: \.self) { chip in
                let active = chipAmount == (Double(chip) ?? 0)
                Button { HapticManager.tap(); UiSoundPlayer.shared.play(.select); chipStr = chip; chipFocused = false } label: {
                    Text(chip)
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextPrimary)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(active ? Color.xuraGold.opacity(0.20) : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(active ? Color.xuraGold : Color.xuraGlassBorder, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.15), value: active)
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
        Button { tapSpin() } label: {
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
        .sheet(isPresented: $showPasswordConfirm) {
            PasswordConfirmSheet(
                title: "CONFIRM SPIN",
                message: "Enter password to place bet"
            ) {
                showPasswordConfirm = false
                Task { await performSpin() }
            } onCancel: {
                showPasswordConfirm = false
            }
            .presentationDetents([.height(440)])
            .presentationDragIndicator(.visible)
        }
    }

    private func tapSpin() {
        HapticManager.spin()
        UiSoundPlayer.shared.play(.spin)
        if UserPrefs.isLiveMode && UserPrefs.confirmBetGame {
            showPasswordConfirm = true
        } else {
            Task { await performSpin() }
        }
    }

    // MARK: - Mode badge (compact, for toolbar)

    private var modeBadgeInline: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 4) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 5, height: 5)
            Text(live ? "LIVE" : "TRIAL")
                .font(.montserrat(9, weight: .bold)).tracking(0.8)
                .foregroundColor(live ? .xuraSuccess : .xuraWarning)
        }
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

    // MARK: - Wheel overlay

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
                .padding(.bottom, 48)
                .opacity(canSkip ? 1 : 0)
                .allowsHitTesting(canSkip)
            }
        }
    }

    // MARK: - TRIAL payout (sum of winnings for each winning bet)

    private func trialPayout(result: Int) -> Double {
        let col1: Set<Int> = [1,4,7,10,13,16,19,22,25,28,31,34]
        let col2: Set<Int> = [2,5,8,11,14,17,20,23,26,29,32,35]
        let col3: Set<Int> = [3,6,9,12,15,18,21,24,27,30,33,36]
        var total = 0.0
        for (code, amount) in bets {
            let mult: Double?
            switch code {
            case "n\(result)":                                             mult = 36
            case "r" where rouletteRedNums.contains(result):              mult = 2
            case "b" where !rouletteRedNums.contains(result) && result != 0: mult = 2
            case "e" where result != 0 && result % 2 == 0:                mult = 2
            case "o" where result % 2 != 0:                               mult = 2
            case "l" where (1...18).contains(result):                     mult = 2
            case "h" where (19...36).contains(result):                    mult = 2
            case "d1" where (1...12).contains(result):                    mult = 3
            case "d2" where (13...24).contains(result):                   mult = 3
            case "d3" where (25...36).contains(result):                   mult = 3
            case "c1" where col1.contains(result):                        mult = 3
            case "c2" where col2.contains(result):                        mult = 3
            case "c3" where col3.contains(result):                        mult = 3
            default:                                                       mult = nil
            }
            if let m = mult { total += amount * m }
        }
        return total
    }

    // MARK: - TRIAL win check

    private func trialIsWin(result: Int) -> Bool {
        let col1: Set<Int> = [1,4,7,10,13,16,19,22,25,28,31,34]
        let col2: Set<Int> = [2,5,8,11,14,17,20,23,26,29,32,35]
        let col3: Set<Int> = [3,6,9,12,15,18,21,24,27,30,33,36]
        for code in bets.keys {
            if code == "n\(result)"                                             { return true }
            if code == "r",  rouletteRedNums.contains(result)                  { return true }
            if code == "b",  !rouletteRedNums.contains(result), result != 0    { return true }
            if code == "e",  result != 0, result % 2 == 0                      { return true }
            if code == "o",  result % 2 != 0                                   { return true }
            if code == "l",  (1...18).contains(result)                         { return true }
            if code == "h",  (19...36).contains(result)                        { return true }
            if code == "d1", (1...12).contains(result)                         { return true }
            if code == "d2", (13...24).contains(result)                        { return true }
            if code == "d3", (25...36).contains(result)                        { return true }
            if code == "c1", col1.contains(result)                             { return true }
            if code == "c2", col2.contains(result)                             { return true }
            if code == "c3", col3.contains(result)                             { return true }
        }
        return false
    }

    // MARK: - Spin action

    private func performSpin() async {
        isBetting   = true
        errorMsg    = ""
        chipFocused = false

        // TRIAL mode: compute result upfront, update balance, show wheel
        if !UserPrefs.isLiveMode {
            let result  = rouletteWheelOrder.randomElement() ?? 0
            let payout  = trialPayout(result: result)
            let betAmt  = totalBet
            let newBal  = UserPrefs.trialBalance - betAmt + payout
            UserPrefs.trialBalance = newBal
            gameBalance = Decimal(newBal)
            pendingWon     = payout > 0
            pendingDisplay = String(format: "%.1f XRP", betAmt)
            wheelNum = result
            spinID  += 1
            bets.removeAll()
            withAnimation(.easeIn(duration: 0.25)) { showWheel = true }
            isBetting = false
            return
        }

        // LIVE mode: submit transaction, show idle wheel, wait for WebSocket result
        guard let wallet = coordinator.wallet,
              let address = UserPrefs.walletAddress else {
            errorMsg  = "Wallet not loaded."
            isBetting = false
            return
        }

        let ref     = UserPrefs.referralCode
        let betsStr = bets.map { code, amount -> String in
            let fmt = amount.truncatingRemainder(dividingBy: 1) == 0
                ? "\(Int(amount))"
                : String(format: "%.1f", amount)
            return "\(code)@\(fmt)"
        }
        .sorted().joined(separator: ",")
        let memo = "RLT:\(betsStr):\(ref)"
        let drops   = UInt64(((totalBet * 10).rounded()) * 100_000)
        let betSnap = totalBet   // capture before bets.removeAll()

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

            // Transaction sent — show idle wheel
            wheelNum = nil
            spinID  += 1
            bets.removeAll()
            withAnimation(.easeIn(duration: 0.25)) { showWheel = true }

            liveWaitTask = Task { @MainActor in
                do {
                    let event = try await XrplWebSocket.shared.waitForPayment(
                        timeout: TimeInterval(UserPrefs.betTimeout)
                    )
                    if let r = parseLiveResult(event, betAmount: betSnap) {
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

    // MARK: - LIVE result parsing (roulette format: RLT:number:WIN/LOSS)

    private func parseLiveResult(_ event: [String: Any], betAmount: Double) -> (number: Int, isWin: Bool, message: String)? {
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
            if parts[1] == "LOTTO" {
                won = true; number = 0
            } else {
                number = Int(parts[1]) ?? 0
                won    = parts[2] == "WIN"
            }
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
        RouletteGameView()
            .environment(AppCoordinator())
    }
}
