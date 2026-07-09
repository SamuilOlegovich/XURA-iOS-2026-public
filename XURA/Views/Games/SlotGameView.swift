import SwiftUI

struct SlotGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var amountStr:   String   = ""
    @State private var errorMsg:    String   = ""
    @State private var gameBalance: Decimal? = nil
    @State private var showPasswordConfirm   = false

    // Decorative reel params: (speed cells/s, start phase)
    // Different speeds + offsets so each reel looks independent
    private let decoParams: [(speed: Double, offset: Double)] = [
        (2.6, 0.0),   // left  — medium
        (2.0, 2.5),   // center — slowest
        (3.1, 4.8),   // right  — fastest
    ]

    @FocusState private var amountFocused: Bool

    private let reelGap:   CGFloat = 8
    private let reelCellH: CGFloat = 88

    private var roundedAmount: Double { parseBetAmount(amountStr) }
    private var validDrops: UInt64? {
        let r = roundedAmount
        guard r >= 0.1, r <= 100 else { return nil }
        return UInt64(r * 1_000_000)
    }
    private var canSpin: Bool {
        guard validDrops != nil else { return false }
        if UserPrefs.isLiveMode { return coordinator.wallet != nil }
        return true
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                GameBalanceBadge(balance: gameBalance, accent: .xuraPurple)
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                // ── Decorative spinning reels (non-interactive) ──────────
                GeometryReader { geo in
                    let cw = (geo.size.width - reelGap * 2) / 3
                    HStack(spacing: reelGap) {
                        ForEach(0..<3, id: \.self) { i in
                            DecorativeSlotReelView(
                                reelIndex:   i,
                                speed:       decoParams[i].speed,
                                startOffset: decoParams[i].offset,
                                reelW:       cw
                            )
                        }
                    }
                    .frame(width: geo.size.width, height: reelCellH * 3)
                }
                .frame(height: reelCellH * 3)
                .padding(.horizontal, 24)
                .allowsHitTesting(false)

                Spacer()

                // ── Bet controls ─────────────────────────────────────────
                VStack(spacing: 12) {
                    amountSection
                    chipRow
                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro)
                            .foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                    }
                    spinButton
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .onTapGesture { amountFocused = false }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraPurple)
                }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("SLOT MACHINE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    modeBadge
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.push(.rulesSlot) } label: {
                    Image(systemName: "questionmark.circle").foregroundColor(.xuraPurple)
                }
            }
        }
        .sheet(isPresented: $showPasswordConfirm) {
            PasswordConfirmSheet(
                title: "CONFIRM BET",
                message: "Enter password to place bet"
            ) {
                showPasswordConfirm = false
                coordinator.push(.slotSpin(bet: roundedAmount))
            } onCancel: {
                showPasswordConfirm = false
            }
            .presentationDetents([.height(440)])
            .presentationDragIndicator(.visible)
        }
        .onAppear { Task { await loadBalance() } }
    }

    // MARK: - Bet UI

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
                .xuraActionCard(border: validDrops != nil ? .xuraPurple : .xuraGlassBorder)
                .onChange(of: amountStr) { _, new in
                    amountStr = sanitizeBetInput(new)
                    errorMsg  = ""
                }
        }
    }

    private var chipRow: some View {
        HStack(spacing: 8) {
            ForEach(["0.1", "0.5", "1.0", "2.0", "5.0"], id: \.self) { chip in
                Button {
                    HapticManager.tap()
                    UiSoundPlayer.shared.play(.select)
                    amountStr     = chip
                    amountFocused = false
                } label: {
                    Text(chip)
                        .font(.montserrat(12, weight: .semibold))
                        .foregroundColor(.xuraTextPrimary)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(roundedAmount == Double(chip)
                                    ? Color.xuraPurple.opacity(0.20)
                                    : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(roundedAmount == Double(chip)
                                              ? Color.xuraPurple
                                              : Color.xuraGlassBorder,
                                              lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.15), value: amountStr)
            }
        }
    }

    private var spinButton: some View {
        Button { tapSpin() } label: {
            Group {
                if let _ = validDrops {
                    let label = roundedAmount >= 1
                        ? String(format: "%.0f", roundedAmount)
                        : String(format: "%.1f", roundedAmount)
                    Text("SPIN  —  \(label) XRP")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                } else {
                    Text("SPIN")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraTextTertiary)
                }
            }
            .frame(height: 56).frame(maxWidth: .infinity)
            .background(canSpin ? Color.xuraPurple : Color.xuraGlassFill)
            .clipShape(RoundedRectangle(cornerRadius: 20))
        }
        .disabled(!canSpin)
        .animation(.easeInOut(duration: 0.2), value: canSpin)
    }

    private var modeBadge: some View {
        let live = UserPrefs.isLiveMode
        return HStack(spacing: 4) {
            Circle().fill(live ? Color.xuraSuccess : Color.xuraWarning).frame(width: 5, height: 5)
            Text(live ? "LIVE" : "TRIAL")
                .font(.montserrat(9, weight: .bold)).tracking(0.8)
                .foregroundColor(live ? .xuraSuccess : .xuraWarning)
        }
    }

    private func tapSpin() {
        guard canSpin else { return }
        HapticManager.spin()
        UiSoundPlayer.shared.play(.spin)
        if UserPrefs.isLiveMode && UserPrefs.confirmBetGame {
            showPasswordConfirm = true
        } else {
            coordinator.push(.slotSpin(bet: roundedAmount))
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
        } catch XrplError.accountNotFound {
            gameBalance = 0
        } catch {}
    }
}

#Preview {
    NavigationStack {
        SlotGameView()
            .environment(AppCoordinator())
    }
}
