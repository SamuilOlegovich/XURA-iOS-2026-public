import SwiftUI

struct SendPaymentView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var toAddress   = ""
    @State private var amountStr   = ""
    @State private var tagStr      = ""
    @State private var errorMsg    = ""
    @State private var successHash = ""
    @State private var isSending   = false
    @State private var showConfirm          = false
    @State private var showPasswordConfirm  = false
    @State private var showSentOverlay      = false
    @State private var sentAmount           = ""
    @State private var sentDestination      = ""
    @State private var balance: Decimal? = nil
    @State private var balanceLoading = false
    @FocusState private var focusedField: Field?

    private enum Field { case address, amount, tag }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            if showSentOverlay {
                PaymentSentOverlay(amount: sentAmount, destination: sentDestination) {
                    withAnimation(.easeOut(duration: 0.3)) { showSentOverlay = false }
                    coordinator.pop()
                }
                .zIndex(10)
            }

            ScrollView {
                VStack(spacing: 0) {
                    // ── Balance card ─────────────────────────────────────────
                    balanceCard.padding(.horizontal, 24).padding(.bottom, 20)

                    // ── Address ─────────────────────────────────────────────
                    fieldLabel("Destination Address")

                    HStack(spacing: 0) {
                        TextField("", text: $toAddress,
                                  prompt: Text(verbatim: "rHb9CJAWyB4rj91VRWn96DkukG4bwdtyTh").foregroundColor(.xuraTextTertiary))
                            .font(.montserrat(13))
                            .foregroundColor(.white)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .focused($focusedField, equals: .address)
                            .onChange(of: toAddress) { _, _ in clearFeedback() }

                        Button { UiSoundPlayer.shared.play(.tap); coordinator.push(.scanQR) } label: {
                            Image(systemName: "qrcode.viewfinder")
                                .font(.title3)
                                .foregroundColor(.xuraCyan)
                                .padding(.leading, 8)
                        }
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 56)
                    .xuraActionCard(border: toAddress.count > 24 ? .xuraCyan : .xuraGlassBorder)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)

                    // ── Amount ──────────────────────────────────────────────
                    fieldLabel("Amount (XRP)")

                    TextField("", text: $amountStr,
                              prompt: Text("0.000000").foregroundColor(.xuraTextTertiary))
                        .font(.montserrat(16))
                        .foregroundColor(.white)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.center)
                        .focused($focusedField, equals: .amount)
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                        .xuraActionCard(border: validAmountDrops != nil ? .xuraSuccess : .xuraGlassBorder)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                        .onChange(of: amountStr) { _, _ in clearFeedback() }

                    // ── Destination tag ──────────────────────────────────────
                    fieldLabel("Destination Tag  (optional)")

                    TextField("", text: $tagStr,
                              prompt: Text("Tag number").foregroundColor(.xuraTextTertiary))
                        .font(.montserrat(16))
                        .foregroundColor(.white)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .focused($focusedField, equals: .tag)
                        .padding(.horizontal, 16)
                        .frame(height: 56)
                        .xuraActionCard(border: .xuraGlassBorder)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)

                    // ── Feedback ────────────────────────────────────────────
                    if !errorMsg.isEmpty {
                        Text(errorMsg)
                            .font(.xuraMicro)
                            .foregroundColor(.xuraError)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                            .padding(.bottom, 16)
                    }

                    if !successHash.isEmpty {
                        VStack(spacing: 4) {
                            Label("Payment sent!", systemImage: "checkmark.circle.fill")
                                .font(.xuraCardTitle)
                                .foregroundColor(.xuraSuccess)
                            Text("TX: \(successHash.prefix(16))…")
                                .font(.xuraMicro)
                                .foregroundColor(.xuraTextTertiary)
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)
                    }

                    // ── SEND button ──────────────────────────────────────────
                    Button { tapSend() } label: {
                        ZStack {
                            if isSending {
                                ProgressView().tint(.xuraBlack)
                            } else {
                                Text("SEND")
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraBlack)
                            }
                        }
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(canSend ? Color.xuraPink : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .disabled(!canSend || isSending)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.2), value: canSend)
                    .padding(.bottom, 40)
                }
                .padding(.top, 16)
            }
            .refreshable { await fetchBalance() }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("SEND XRP").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
        .alert("Confirm Payment", isPresented: $showConfirm) {
            Button("Send", role: .destructive) { Task { await performSend() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Send \(amountStr) XRP to:\n\(toAddress)")
        }
        .sheet(isPresented: $showPasswordConfirm) {
            PasswordConfirmSheet(
                title: "CONFIRM SEND",
                message: "Send \(amountStr) XRP to\n\(toAddress.prefix(16))…"
            ) {
                showPasswordConfirm = false
                Task { await performSend() }
            } onCancel: {
                showPasswordConfirm = false
            }
            .presentationDetents([.height(440)])
            .presentationDragIndicator(.visible)
        }
        .onTapGesture { focusedField = nil }
        .onAppear {
            if let scanned = coordinator.scannedQR {
                toAddress = scanned
                coordinator.scannedQR = nil
            }
        }
        .task { await fetchBalance() }
    }

    // MARK: - Balance display

    private var balanceCard: some View {
        VStack(spacing: 6) {
            Text("YOUR BALANCE")
                .font(.montserrat(10, weight: .semibold))
                .tracking(1.4)
                .foregroundColor(.xuraTextTertiary)

            if balanceLoading {
                ProgressView().tint(.xuraCyan)
                    .frame(height: 36)
            } else {
                Text(formattedBalance)
                    .font(.xuraBalance)
                    .foregroundColor(.xuraTextPrimary)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    private var formattedBalance: String { formatXRPBalance(balance) }

    private func fetchBalance() async {
        guard let address = UserPrefs.walletAddress else { return }
        balanceLoading = true
        do {
            balance = try await XrplClient.fetchBalance(address: address)
        } catch XrplError.accountNotFound {
            balance = 0
        } catch {}
        balanceLoading = false
    }

    // MARK: - Computed

    private var validAmountDrops: UInt64? {
        guard let d = Double(amountStr), d > 0 else { return nil }
        let drops = d * 1_000_000
        guard drops < Double(UInt64.max) else { return nil }
        return UInt64(drops)
    }

    private var canSend: Bool {
        toAddress.count >= 25 && validAmountDrops != nil
    }

    // MARK: - Actions

    private func fieldLabel(_ title: String) -> some View {
        Text(title)
            .font(.xuraMicro)
            .tracking(1.2)
            .foregroundColor(.xuraTextTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.bottom, 6)
    }

    private func clearFeedback() {
        errorMsg = ""
        successHash = ""
    }

    private func tapSend() {
        focusedField = nil
        guard let _ = validAmountDrops else { return }
        if coordinator.wallet == nil {
            errorMsg = "Wallet not loaded. Lock the app and unlock again."
            return
        }
        if UserPrefs.confirmSendWallet {
            showPasswordConfirm = true
        } else {
            showConfirm = true
        }
    }

    private func performSend() async {
        guard let wallet = coordinator.wallet,
              let drops  = validAmountDrops
        else { return }

        isSending  = true
        clearFeedback()

        let dest = toAddress.trimmingCharacters(in: .whitespaces)
        let tag: UInt32? = tagStr.isEmpty ? nil : UInt32(tagStr)

        do {
            async let infoTask   = XrplClient.fetchAccountInfo(address: wallet.address)
            async let feeTask    = XrplClient.fetchFee()
            async let ledgerTask = XrplClient.fetchCurrentLedgerIndex()
            let (info, fee, ledger) = try await (infoTask, feeTask, ledgerTask)

            let params = XrplTxSigner.PaymentParams(
                wallet:             wallet,
                destination:        dest,
                destinationTag:     tag,
                amountDrops:        drops,
                feeDrops:           fee,
                sequence:           info.sequence,
                lastLedgerSequence: ledger + 4,
                memoData:           nil,
                memoType:           nil
            )
            let blob = try XrplTxSigner.sign(params)
            let hash = try await XrplClient.submit(txBlob: blob)

            successHash     = hash
            sentAmount      = amountStr
            sentDestination = dest
            toAddress       = ""
            amountStr       = ""
            tagStr          = ""
            HapticManager.send()
            UiSoundPlayer.shared.play(.send)
            withAnimation { showSentOverlay = true }
        } catch {
            errorMsg = error.localizedDescription
        }

        isSending = false
    }
}

#Preview {
    NavigationStack {
        SendPaymentView()
            .environment(AppCoordinator())
    }
}
