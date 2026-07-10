import SwiftUI

struct RulesSlotView: View {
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
                            Circle()
                                .fill(Color.xuraPurple.opacity(0.12))
                                .frame(width: 80, height: 80)
                            Image(systemName: "square.grid.3x3.fill")
                                .resizable().scaledToFit().frame(width: 38)
                                .foregroundColor(.xuraPurple)
                        }
                        Spacer()
                    }
                    .padding(.top, 32).padding(.bottom, 24)

                    // HOW TO PLAY
                    rulesSection(title: "HOW TO PLAY", color: .xuraGold) {
                        ruleItem("Enter a bet amount between 0.1 and 100 XRP.")
                        ruleItem("Tap SPIN — the bet is sent as an on-chain transaction.")
                        ruleItem("Three reels spin and stop one by one, left to right.")
                        ruleItem("All 5 paylines are checked automatically after the reels stop.")
                        ruleItem("Winning lines are highlighted with their payout multiplier.")
                        ruleItem("Multiple lines can win on a single spin — payouts stack.")
                    }
                    .padding(.bottom, 20)

                    // SYMBOLS
                    rulesSection(title: "SYMBOLS & PAYOUTS", color: .xuraPurple) {
                        symbolRow("JKPT", "⭐  Jackpot", "×100", .xuraPink)
                        symbolRow("WHAL", "🐟  Whale",   "×50",  .xuraPurple)
                        symbolRow("DIA",  "💎  Diamond", "×20",  Color(red: 0.60, green: 0.92, blue: 1.00))
                        symbolRow("MOON", "🌙  Moon",    "×10",  .xuraGold)
                        symbolRow("RKT",  "🚀  Rocket",  "×5",   .xuraOrange)
                        symbolRow("XRP",  "✕   XRP",     "×2",   .xuraCyan)
                        symbolRow("WILD", "⚡  Wild",    "SUB",  .xuraSuccess)
                    }
                    .padding(.bottom, 20)

                    // PAYLINES
                    rulesSection(title: "PAYLINES  (5 ACTIVE)", color: .xuraCyan) {
                        paylineRow("Middle row",               "—  —  —",  Color(red: 1.00, green: 0.69, blue: 0.00))
                        paylineRow("Top row",                  "—  —  —",  Color(red: 0.00, green: 0.83, blue: 1.00))
                        paylineRow("Bottom row",               "—  —  —",  Color(red: 0.25, green: 1.00, blue: 0.56))
                        paylineRow("Diagonal ↘ (top-left → bottom-right)", "╲",  Color(red: 1.00, green: 0.42, blue: 0.00))
                        paylineRow("Diagonal ↗ (bottom-left → top-right)", "╱",  Color(red: 1.00, green: 0.25, blue: 0.75))
                    }
                    .padding(.bottom, 20)

                    // WILD
                    rulesSection(title: "WILD SYMBOL", color: .xuraSuccess) {
                        ruleItem("Wild (⚡) substitutes for any other symbol on a payline.")
                        ruleItem("One or two Wilds complete a line with matching symbols.")
                        ruleItem("Three Wilds alone do not form a winning combination.")
                        ruleItem("Wild has no direct payout — it only multiplies other wins.")
                    }
                    .padding(.bottom, 20)

                    // REEL WEIGHTS
                    rulesSection(title: "REEL WEIGHTS", color: .xuraTextTertiary) {
                        limitRow("XRP",     "35.7 %  (most common)")
                        limitRow("Rocket",  "23.8 %")
                        limitRow("Moon",    "17.9 %")
                        limitRow("Diamond", "11.9 %")
                        limitRow("Whale",   " 6.0 %")
                        limitRow("Wild",    " 3.6 %")
                        limitRow("Jackpot", " 1.2 %  (rarest)")
                    }
                    .padding(.bottom, 20)

                    // LIMITS
                    rulesSection(title: "LIMITS", color: .xuraTextTertiary) {
                        limitRow("Minimum bet",       "0.1 XRP")
                        limitRow("Maximum bet",       "100 XRP")
                        limitRow("Active paylines",   "5 (always all)")
                        limitRow("Response timeout",  "configurable: 1–5 min")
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
                    Image(systemName: "chevron.left").foregroundColor(.xuraPurple)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("RULES — SLOT MACHINE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }

    // MARK: - Helpers

    private func symbolRow(_ code: String, _ name: LocalizedStringKey, _ mult: String, _ color: Color) -> some View {
        HStack(spacing: 0) {
            Text(code)
                .font(.montserrat(10, weight: .bold))
                .tracking(0.8)
                .foregroundColor(color)
                .frame(width: 38, alignment: .leading)
            Text(name)
                .font(.xuraBody)
                .foregroundColor(.xuraTextPrimary)
            Spacer()
            Text(mult)
                .font(.montserrat(15, weight: .bold))
                .foregroundColor(.xuraGold)
                .frame(width: 48, alignment: .trailing)
        }
    }

    private func paylineRow(_ name: LocalizedStringKey, _ shape: String, _ color: Color) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 4, height: 20)
            Text(name)
                .font(.xuraBody)
                .foregroundColor(.xuraTextPrimary)
            Spacer()
        }
    }
}

#Preview {
    NavigationStack { RulesSlotView().environment(AppCoordinator()) }
}
