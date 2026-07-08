import SwiftUI

struct RulesNumberView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle().fill(Color.xuraCyan.opacity(0.12)).frame(width: 80, height: 80)
                            Image(systemName: "number.circle.fill")
                                .resizable().scaledToFit().frame(width: 42).foregroundColor(.xuraCyan)
                        }
                        Spacer()
                    }
                    .padding(.top, 32).padding(.bottom, 24)

                    rulesSection(title: "HOW TO PLAY", color: .xuraGold) {
                        ruleItem("Pick any number from 1 to 36.")
                        ruleItem("Note: 0 (zero) is NOT available for Guess the Number.")
                        ruleItem("Enter a bet amount between 0.1 and 100 XRP.")
                        ruleItem("Tap BET ON {number} — the transaction is sent on-chain.")
                        ruleItem("The server generates a random number 0–36 and returns the result.")
                        ruleItem("If your number matches — you win ×36!")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "PAYOUTS", color: .xuraCyan) {
                        payoutRow("Exact match", "×36", "Your number equals the drawn number")
                        payoutRow("Any other result", "LOSE", "Including zero")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "EXAMPLE", color: .xuraMagenta) {
                        ruleItem("You bet 1 XRP on number 7.")
                        ruleItem("Server draws 7 → you receive 36 XRP.")
                        ruleItem("Server draws 3 → you receive 0.000012 XRP (symbolic loss transaction).")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "BONUS ROUNDS", color: .xuraMagenta) {
                        ruleItem("JACKPOT — triggered randomly, displayed as WIN.")
                        ruleItem("LOTO — daily lottery, also shown as WIN.")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "LIMITS", color: .xuraTextTertiary) {
                        limitRow("Minimum bet", "0.1 XRP")
                        limitRow("Maximum bet", "100 XRP")
                        limitRow("Number range", "1–36")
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
                Text("RULES — GUESS THE NUMBER").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

#Preview {
    NavigationStack { RulesNumberView().environment(AppCoordinator()) }
}
