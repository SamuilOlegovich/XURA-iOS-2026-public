import SwiftUI

struct WalletView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var balance: Decimal? = nil
    @State private var isLoading = false
    @State private var isMainnet = UserPrefs.isMainnet

    @State private var btnOffset:    [CGFloat] = [120, 120, 120]
    @State private var btnOpacity:   [Double]  = [0, 0, 0]
    @State private var balanceOpacity: Double  = 0
    @State private var balanceOffset:  CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 0) {
                    // Logo (tap → games)
                    Button { UiSoundPlayer.shared.play(.tap); coordinator.selectedTab = 1 } label: {
                        XuraLogo(animationDelay: 0.80)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 24)
                    .padding(.bottom, 20)

                    balanceSection
                        .opacity(balanceOpacity)
                        .offset(y: balanceOffset)
                        .padding(.bottom, 16)

                    Spacer(minLength: 0)

                    // Action buttons — bottom-to-top cascade entry
                    VStack(spacing: 12) {
                        XuraCardButton(
                            title: "SEND",
                            subtitle: "Send XRP payment",
                            systemIcon: "paperplane.fill",
                            color: .xuraPink,
                            glowDelay: 0,
                            iconSize: 28
                        ) { UiSoundPlayer.shared.play(.tap); coordinator.push(.sendPayment) }
                        .offset(y: btnOffset[0])
                        .opacity(btnOpacity[0])

                        XuraCardButton(
                            title: "REQUEST",
                            subtitle: "Show your QR code",
                            systemIcon: "qrcode.viewfinder",
                            color: .xuraCyan,
                            glowDelay: 0.63,
                            iconSize: 28
                        ) { UiSoundPlayer.shared.play(.tap); coordinator.push(.receivePayment) }
                        .offset(y: btnOffset[1])
                        .opacity(btnOpacity[1])

                        XuraCardButton(
                            title: "HISTORY",
                            subtitle: "Transaction history",
                            systemIcon: "clock.arrow.circlepath",
                            color: .xuraGold,
                            glowDelay: 1.26,
                            iconSize: 28
                        ) { UiSoundPlayer.shared.play(.tap); coordinator.push(.transactionHistory) }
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
        .onAppear {
            isMainnet = UserPrefs.isMainnet
            playEntryAnimation()
        }
    }

    private func playEntryAnimation() {
        guard UserPrefs.animationsEnabled else {
            btnOffset      = [0, 0, 0]
            btnOpacity     = [1, 1, 1]
            balanceOpacity = 1
            balanceOffset  = 0
            return
        }
        btnOffset      = [120, 120, 120]
        btnOpacity     = [0, 0, 0]
        balanceOpacity = 0
        balanceOffset  = 12
        let delays: [Double] = [0.24, 0.12, 0.00]
        for i in 0..<3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 + delays[i]) {
                HapticManager.tap()
                withAnimation(.spring(response: 0.48, dampingFraction: 0.72)) {
                    btnOffset[i]  = 0
                    btnOpacity[i] = 1
                }
            }
        }
        // Logo pop-in at t=0.80
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.80) {
            HapticManager.tap()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
            HapticManager.tap()
            withAnimation(.easeInOut(duration: 0.75)) {
                balanceOpacity = 1
                balanceOffset  = 0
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
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
    }

    private var formattedBalance: String { formatXRPBalance(balance) }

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
