import SwiftUI

struct BecomeReferralView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var isWaiting   = false
    @State private var errorMsg    = ""
    @State private var showRestore = false

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            if isWaiting {
                waitingOverlay
            } else {
                GeometryReader { geo in
                    ScrollView {
                        VStack(spacing: 0) {
                            ZStack {
                                Circle().fill(Color.xuraGold.opacity(0.10)).frame(width: 100, height: 100)
                                Image(systemName: "person.badge.plus.fill")
                                    .resizable().scaledToFit().frame(width: 48).foregroundColor(.xuraGold)
                            }
                            .padding(.top, 40).padding(.bottom, 24)

                            Text("BECOME A REFERRAL")
                                .font(.xuraScreenTitle)
                                .foregroundColor(.xuraTextPrimary)
                                .padding(.bottom, 12)

                            Text("Register your XRP address as a referral.\nYou'll receive a unique code — share it with other players and earn rewards every time they place a bet.")
                                .font(.xuraBody)
                                .foregroundColor(.xuraTextTertiary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                                .padding(.bottom, 32)

                            Text("66 XRP")
                                .font(.montserrat(40, weight: .bold))
                                .foregroundColor(.xuraGold)
                                .padding(.bottom, 4)
                            Text("one-time registration fee")
                                .font(.xuraMicro).tracking(1.0)
                                .foregroundColor(.xuraTextTertiary)
                                .padding(.bottom, 8)

                            if !errorMsg.isEmpty {
                                Text(errorMsg)
                                    .font(.xuraMicro).foregroundColor(.xuraError)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24).padding(.bottom, 8)
                            }

                            Spacer(minLength: 0)

                            VStack(spacing: 12) {
                                XuraCardButton(
                                    title: "REGISTER — 66 XRP",
                                    subtitle: "Get your unique referral code",
                                    systemIcon: "person.badge.plus.fill",
                                    color: .xuraCyan
                                ) { Task { await performReferral(isRestore: false) } }

                                Text("— or —")
                                    .font(.xuraMicro).foregroundColor(.xuraTextTertiary)

                                XuraCardButton(
                                    title: "RESTORE CODE — 13 XRP",
                                    subtitle: "Recover a previously issued code",
                                    systemIcon: "arrow.clockwise",
                                    color: .xuraTextTertiary
                                ) { Task { await performReferral(isRestore: true) } }
                            }
                            .padding(.horizontal, 24)
                            .padding(.bottom, 40)
                        }
                        .frame(minHeight: geo.size.height)
                    }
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
                Text("BECOME A REFERRAL").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }

    private var waitingOverlay: some View {
        VStack(spacing: 24) {
            Spacer()
            ProgressView()
                .scaleEffect(1.8)
                .tint(.xuraGold)
            Text("Waiting for server response…")
                .font(.xuraBody)
                .foregroundColor(.xuraTextTertiary)
            Text("Do not close the app.")
                .font(.xuraMicro)
                .foregroundColor(.xuraTextTertiary.opacity(0.6))
            Spacer()
        }
    }

    private func performReferral(isRestore: Bool) async {
        guard let wallet = coordinator.wallet,
              let address = UserPrefs.walletAddress else {
            errorMsg = "Wallet not loaded. Lock and unlock the app."
            return
        }

        isWaiting = true
        errorMsg  = ""

        let drops: UInt64 = isRestore ? 13_000_000 : 66_000_000
        let memo  = isRestore ? "REF:REC" : "REF"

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

            // Wait for RLT:REF:CODE:{code} response
            let event = try await XrplWebSocket.shared.waitForPayment(timeout: 300)
            let code  = parseRefCode(from: event)

            if let code {
                UserPrefs.referralCode = code
                coordinator.push(.yourReferral)
            } else {
                errorMsg = "Server responded but code not found. Check transaction history."
            }
        } catch {
            errorMsg = error.localizedDescription
        }

        isWaiting = false
    }

    private func parseRefCode(from event: [String: Any]) -> String? {
        guard let tx    = event["transaction"] as? [String: Any],
              let memos = tx["Memos"] as? [[String: Any]],
              let memo  = memos.first?["Memo"] as? [String: Any],
              let hex   = memo["MemoData"] as? String,
              let bytes = Data(hexString: hex),
              let text  = String(data: bytes, encoding: .utf8)?.uppercased()
        else { return nil }
        // Format: RLT:REF:CODE:{code}
        let parts = text.components(separatedBy: ":")
        guard parts.count >= 4,
              parts[0] == "RLT", parts[1] == "REF", parts[2] == "CODE"
        else { return nil }
        return parts[3]
    }
}

#Preview {
    NavigationStack { BecomeReferralView().environment(AppCoordinator()) }
}
