import SwiftUI

struct WalletView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var balance: Decimal? = nil
    @State private var isLoading = false
    @State private var isMainnet = UserPrefs.isMainnet

    @State private var btnOffset:  [CGFloat] = [120, 120, 120]
    @State private var btnOpacity: [Double]  = [0, 0, 0]

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    // Logo (tap → games)
                    Button { coordinator.push(.selectGame) } label: {
                        XuraLogo(animationDelay: 0.42)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 24)
                    .padding(.bottom, 20)

                    balanceSection
                        .padding(.bottom, 16)

                    Spacer(minLength: 0)

                    // Action buttons — bottom-to-top cascade entry
                    VStack(spacing: 12) {
                        XuraCardButton(
                            title: "SEND",
                            subtitle: "Send XRP payment",
                            systemIcon: "paperplane.fill",
                            color: .xuraPink
                        ) { coordinator.push(.sendPayment) }
                        .offset(y: btnOffset[0])
                        .opacity(btnOpacity[0])

                        XuraCardButton(
                            title: "REQUEST",
                            subtitle: "Show your QR code",
                            systemIcon: "qrcode",
                            color: .xuraCyan
                        ) { coordinator.push(.receivePayment) }
                        .offset(y: btnOffset[1])
                        .opacity(btnOpacity[1])

                        XuraCardButton(
                            title: "HISTORY",
                            subtitle: "Transaction history",
                            systemIcon: "clock.fill",
                            color: .xuraGold
                        ) { coordinator.push(.transactionHistory) }
                        .offset(y: btnOffset[2])
                        .opacity(btnOpacity[2])
                    }
                    .padding(.bottom, 40)
                }
                .frame(minHeight: geo.size.height)
            }
            .refreshable { await refreshBalance() }
        }
        .task { await refreshBalance() }
        .onAppear { playEntryAnimation() }
    }

    private func playEntryAnimation() {
        // Reset to hidden first (no animation)
        btnOffset  = [120, 120, 120]
        btnOpacity = [0, 0, 0]

        // Bottom → top: HISTORY[2] first, REQUEST[1], SEND[0] last
        let delays: [Double] = [0.24, 0.12, 0.00]
        for i in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 + delays[i]) {
                withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                    btnOffset[i]  = 0
                    btnOpacity[i] = 1
                }
            }
        }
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
        return String(format: "%.2f XRP", (b as NSDecimalNumber).doubleValue)
    }

    private func refreshBalance() async {
        guard let address = UserPrefs.walletAddress else { return }
        isLoading = true
        do {
            balance = try await XrplClient.fetchBalance(address: address)
        } catch XrplError.accountNotFound {
            balance = 0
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
