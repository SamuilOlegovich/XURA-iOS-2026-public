import SwiftUI

struct InfoView: View {
    @Environment(AppCoordinator.self) private var coordinator
    private let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    XuraLogo(size: 100)
                        .padding(.top, 32)
                    Text("XURA v\(version)")
                        .font(.montserrat(18, weight: .bold))
                        .foregroundColor(.xuraTextPrimary)
                        .padding(.top, 12)
                    Text("Non-custodial XRP Wallet + Blockchain Games")
                        .font(.xuraMicro)
                        .tracking(0.8)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.top, 6)
                        .padding(.bottom, 32)
                        .padding(.horizontal, 32)

                    infoSection("ABOUT", icon: "info.circle.fill", color: .xuraCyan) {
                        Text("XURA is a fully non-custodial XRP Ledger wallet with built-in blockchain-powered games. Your seed phrase never leaves your device — all transactions are signed locally and broadcast directly to the XRPL network.")
                            .font(.xuraBody).foregroundColor(.xuraTextPrimary)
                    }
                    .padding(.horizontal, 24).padding(.bottom, 16)

                    infoSection("ADVANTAGES", icon: "checkmark.seal.fill", color: .xuraGold) {
                        VStack(alignment: .leading, spacing: 8) {
                            bulletPoint("100% on-chain — all game results are verifiable on XRPL")
                            bulletPoint("Non-custodial — you control your keys at all times")
                            bulletPoint("Instant settlements — XRP transactions confirm in 3–5 seconds")
                            bulletPoint("Transparent odds — multipliers are fixed and public")
                            bulletPoint("No registration — your XRP address IS your account")
                            bulletPoint("Referral program — earn passive income from invited players")
                            bulletPoint("Open protocol — all bet formats are documented")
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 16)

                    infoSection("OUR GOALS", icon: "target", color: .xuraMagenta) {
                        VStack(alignment: .leading, spacing: 8) {
                            bulletPoint("Make blockchain gaming accessible to everyone")
                            bulletPoint("Prove that fair gaming is possible on a public ledger")
                            bulletPoint("Grow the XRP Ledger ecosystem with real use cases")
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 16)

                    infoSection("NETWORK", icon: "network", color: .xuraIndigo) {
                        VStack(alignment: .leading, spacing: 4) {
                            limitRow("Ledger", "XRP Ledger (XRPL)")
                            limitRow("Consensus", "RPCA (3–5 sec finality)")
                            limitRow("Reserve", "10 XRP per account")
                            limitRow("Min fee", "~0.000012 XRP")
                        }
                    }
                    .padding(.horizontal, 24).padding(.bottom, 40)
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
                Text("ABOUT XURA").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }

    private func infoSection(_ title: String, icon: String, color: Color,
                              @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.montserrat(11, weight: .bold))
                .tracking(1.5)
                .foregroundColor(color)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .xuraGlassCard()
    }

    private func bulletPoint(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                .foregroundColor(.xuraGold).padding(.top, 3)
            Text(text).font(.xuraBody).foregroundColor(.xuraTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    NavigationStack { InfoView().environment(AppCoordinator()) }
}
