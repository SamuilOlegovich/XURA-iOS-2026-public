import SwiftUI

struct InfoReferralView: View {
    @Environment(AppCoordinator.self) private var coordinator

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Spacer()
                        ZStack {
                            Circle().fill(Color.xuraGold.opacity(0.12)).frame(width: 80, height: 80)
                            Image(systemName: "person.badge.plus.fill")
                                .resizable().scaledToFit().frame(width: 38).foregroundColor(.xuraGold)
                        }
                        Spacer()
                    }
                    .padding(.top, 32).padding(.bottom, 24)

                    rulesSection(title: "WHAT IS A REFERRAL?", color: .xuraGold) {
                        ruleItem("A referral is a registered XURA player who earns a commission whenever someone uses their code.")
                        ruleItem("Your referral code is tied to your XRP address on the blockchain — it's permanent and verifiable.")
                    }
                    .padding(.bottom, 16)

                    rulesSection(title: "HOW TO REGISTER", color: .xuraCyan) {
                        ruleItem("Pay a one-time registration fee of 66 XRP.")
                        ruleItem("The server assigns you a unique referral code (e.g. 7483647).")
                        ruleItem("Share your code with other players.")
                    }
                    .padding(.bottom, 16)

                    rulesSection(title: "EARNING REWARDS", color: .xuraMagenta) {
                        ruleItem("Every time a player uses your code when placing a bet, you receive a reward automatically.")
                        ruleItem("Rewards are sent directly to your XRP wallet on-chain — no withdrawal needed.")
                        ruleItem("You can have up to 666,666 active referrals.")
                    }
                    .padding(.bottom, 16)

                    rulesSection(title: "CODE RECOVERY", color: .xuraOrange) {
                        ruleItem("If you lose access to your code, you can restore it for 13 XRP.")
                        ruleItem("The server looks up your wallet address and returns your previously issued code.")
                    }
                    .padding(.bottom, 16)

                    rulesSection(title: "FEES", color: .xuraTextTertiary) {
                        limitRow("Registration", "66 XRP (one-time)")
                        limitRow("Code recovery", "13 XRP")
                        limitRow("Max referrals", "666,666")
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
                Text("ABOUT REFERRALS").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

#Preview {
    NavigationStack { InfoReferralView().environment(AppCoordinator()) }
}
