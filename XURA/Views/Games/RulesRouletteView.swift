import SwiftUI

struct RulesRouletteView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle().fill(Color.xuraGold.opacity(0.12)).frame(width: 80, height: 80)
                            Image(systemName: "circle.grid.cross.fill")
                                .resizable().scaledToFit().frame(width: 40).foregroundColor(.xuraGold)
                        }
                        Spacer()
                    }
                    .padding(.top, 32).padding(.bottom, 24)

                    rulesSection(title: "HOW TO PLAY", color: .xuraGold) {
                        ruleItem("Place one or more bets on the roulette table.")
                        ruleItem("The total of all bets cannot exceed 100 XRP.")
                        ruleItem("Tap SPIN — all bets are sent as a single on-chain transaction.")
                        ruleItem("The server spins the wheel and returns the result number.")
                        ruleItem("All winning bets are paid out; losing bets are forfeited.")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "BET TYPES & PAYOUTS", color: .xuraCyan) {
                        rouletteRow("Straight (n0–n36)", "×36", "Exact number")
                        rouletteRow("Red  (r)", "×2", "Red number")
                        rouletteRow("Black  (b)", "×2", "Black number")
                        rouletteRow("Odd  (o)", "×2", "Odd number, not zero")
                        rouletteRow("Even  (e)", "×2", "Even number, not zero")
                        rouletteRow("Low 1–18  (l)", "×2", "Number 1–18")
                        rouletteRow("High 19–36  (h)", "×2", "Number 19–36")
                        rouletteRow("1st Dozen  (d1)", "×3", "Numbers 1–12")
                        rouletteRow("2nd Dozen  (d2)", "×3", "Numbers 13–24")
                        rouletteRow("3rd Dozen  (d3)", "×3", "Numbers 25–36")
                        rouletteRow("Column 1  (c1)", "×3", "n % 3 == 1")
                        rouletteRow("Column 2  (c2)", "×3", "n % 3 == 2")
                        rouletteRow("Column 3  (c3)", "×3", "n % 3 == 0")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "ZERO RULE", color: .xuraPink) {
                        ruleItem("Zero (0) makes all outside bets lose: Red, Black, Odd, Even, Low, High, Dozens, Columns.")
                        ruleItem("Only a straight bet on 0 (code: n0) wins on zero — payout ×36.")
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "BLACK NUMBERS", color: .xuraTextTertiary) {
                        Text("2, 4, 6, 8, 10, 11, 13, 15, 17, 20, 22, 24, 26, 28, 29, 31, 33, 35")
                            .font(.xuraBody).foregroundColor(.xuraTextTertiary)
                    }
                    .padding(.bottom, 20)

                    rulesSection(title: "LIMITS", color: .xuraTextTertiary) {
                        limitRow("Min bet per position", "0.1 XRP")
                        limitRow("Max total bet", "100 XRP")
                        limitRow("Multi-bet", "combine up to all 14 bet types")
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
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("RULES — ROULETTE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }

    private func rouletteRow(_ label: LocalizedStringKey, _ mult: LocalizedStringKey, _ desc: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(mult)
                .font(.montserrat(13, weight: .bold))
                .foregroundColor(.xuraGold)
                .frame(width: 36, alignment: .trailing)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.xuraBody).foregroundColor(.xuraTextPrimary)
                Text(desc).font(.xuraMicro).foregroundColor(.xuraTextTertiary)
            }
            Spacer()
        }
    }
}

#Preview {
    NavigationStack { RulesRouletteView().environment(AppCoordinator()) }
}
