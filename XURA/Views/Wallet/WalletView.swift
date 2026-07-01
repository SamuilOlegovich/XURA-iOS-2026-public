import SwiftUI

struct WalletView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var balance: Decimal? = nil
    @State private var isLoading = false
    @State private var isMainnet = UserPrefs.isMainnet

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Button { coordinator.push(.selectGame) } label: {
                        XuraLogo()
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 24)
                    .padding(.bottom, 32)

                    balanceSection
                        .padding(.bottom, 40)

                    VStack(spacing: 12) {
                        XuraCardButton(
                            title: "SEND",
                            subtitle: "Send XRP payment",
                            systemIcon: "paperplane.fill",
                            color: .xuraPink
                        ) { coordinator.push(.sendPayment) }

                        XuraCardButton(
                            title: "REQUEST",
                            subtitle: "Show your QR code",
                            systemIcon: "qrcode",
                            color: .xuraCyan
                        ) { coordinator.push(.receivePayment) }

                        XuraCardButton(
                            title: "HISTORY",
                            subtitle: "Transaction history",
                            systemIcon: "clock.fill",
                            color: .xuraGold
                        ) { coordinator.push(.transactionHistory) }
                    }
                    .padding(.bottom, 32)
                }
            }
            .refreshable { await refreshBalance() }
        }
        .task { await refreshBalance() }
    }

    @ViewBuilder
    private var balanceSection: some View {
        VStack(spacing: 8) {
            Text("YOUR BALANCE")
                .font(.montserrat(11))
                .tracking(1.6)
                .foregroundColor(.xuraTextTertiary)

            if !isMainnet {
                Text("TESTNET")
                    .font(.montserrat(10, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(.xuraPurple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.xuraPurple.opacity(0.15))
                    .clipShape(Capsule())
            }

            if isLoading {
                ProgressView()
                    .tint(.xuraCyan)
                    .frame(height: 52)
            } else {
                Text(formattedBalance)
                    .font(.xuraBalance)
                    .foregroundColor(.xuraTextPrimary)
            }
        }
    }

    private var formattedBalance: String {
        guard let b = balance else { return "— XRP" }
        let formatted = (b as NSDecimalNumber).doubleValue
        return String(format: "%.2f XRP", formatted)
    }

    private func refreshBalance() async {
        guard let address = UserPrefs.walletAddress else { return }
        isLoading = true
        do {
            balance = try await XrplClient.fetchBalance(address: address)
        } catch XrplError.accountNotFound {
            balance = 0   // account exists in Keychain but not yet funded on ledger
        } catch {
            // Keep previous balance on network error
        }
        isLoading = false
    }
}

#Preview {
    WalletView()
        .environment(AppCoordinator())
}
