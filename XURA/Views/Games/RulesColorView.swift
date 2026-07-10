import SwiftUI

struct RulesColorView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    // Icon
                    HStack {
                        Spacer()
                        ZStack {
                            Circle().fill(Color.xuraPink.opacity(0.12)).frame(width: 80, height: 80)
                            Image(systemName: "circle.lefthalf.filled")
                                .resizable().scaledToFit().frame(width: 40).foregroundColor(.xuraPink)
                        }
                        Spacer()
                    }
                    .padding(.top, 32).padding(.bottom, 24)

                    rulesSection(title: "HOW TO PLAY", color: .xuraGold) {
                        ruleItem("Choose RED or BLACK before placing your bet.")
                        ruleItem("Enter a bet amount between 0.1 and 100 XRP.")
                        ruleItem("Tap PLACE BET — the transaction is sent on-chain.")
                        ruleItem("The server spins the roulette wheel and reveals the result.")
                        ruleItem("The winning number determines which color wins.")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "PAYOUTS", color: .xuraCyan) {
                        payoutRow("Red / Black", "×2", "If the number is your color")
                        payoutRow("Zero (0)", "LOSE", "Both Red and Black lose on zero")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "BONUS ROUNDS", color: .xuraMagenta) {
                        ruleItem("JACKPOT — triggered randomly by the server, displayed as WIN.")
                        ruleItem("LOTO — daily lottery prize, also shown as a WIN.")
                        ruleItem("Zero LOTO — if zero is drawn, a random player wins the loto fund.")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "LIMITS", color: .xuraTextTertiary) {
                        limitRow("Minimum bet", "0.1 XRP")
                        limitRow("Maximum bet", "100 XRP")
                        limitRow("Bet precision", "up to 6 decimal places")
                        limitRow("Response timeout", "configurable: 1–5 min")
                    }
                    .padding(.bottom, 40)
                }
                .padding(.horizontal, 24)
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
                Text("RULES — GUESS THE COLOR").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

// MARK: - Shared rule helpers (file-private)

func rulesSection(title: LocalizedStringKey, color: Color, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 12) {
        Text(title)
            .font(.montserrat(11, weight: .bold))
            .tracking(1.8)
            .foregroundColor(color)
            .padding(.bottom, 2)
        content()
    }
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .xuraGlassCard()
    .onAppear { HapticManager.tap() }
}

func ruleItem(_ text: LocalizedStringKey) -> some View {
    HStack(alignment: .top, spacing: 10) {
        Circle().fill(Color.xuraTextTertiary).frame(width: 5, height: 5).padding(.top, 6)
        Text(text).font(.xuraBody).foregroundColor(.xuraTextPrimary).fixedSize(horizontal: false, vertical: true)
    }
}

func payoutRow(_ label: LocalizedStringKey, _ payout: LocalizedStringKey, _ note: LocalizedStringKey) -> some View {
    HStack(alignment: .top, spacing: 0) {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            Text(note).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
        }
        Spacer()
        Text(payout).font(.montserrat(17, weight: .bold)).foregroundColor(.xuraGold)
    }
}

func limitRow(_ label: LocalizedStringKey, _ value: LocalizedStringKey) -> some View {
    HStack {
        Text(label).font(.xuraBody).foregroundColor(.xuraTextTertiary)
        Spacer()
        Text(value).font(.xuraBody).foregroundColor(.xuraTextPrimary)
    }
}

#Preview {
    NavigationStack { RulesColorView().environment(AppCoordinator()) }
}
