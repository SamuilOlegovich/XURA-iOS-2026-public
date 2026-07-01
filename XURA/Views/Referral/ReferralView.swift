import SwiftUI

struct ReferralView: View {
    @Environment(AppCoordinator.self) private var coordinator
    private var hasCode: Bool { UserPrefs.referralCode != "0" }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
                    .padding(.top, 24)
                    .padding(.bottom, 12)

                Text("REFERRAL PROGRAM")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 32)

                Spacer()

                VStack(spacing: 12) {
                    XuraCardButton(
                        title: "BECOME A REFERRAL",
                        subtitle: "Register for 66 XRP · earn from every bet",
                        systemIcon: "person.badge.plus.fill",
                        color: .xuraCyan
                    ) { coordinator.push(.becomeReferral) }

                    if hasCode {
                        XuraCardButton(
                            title: "YOUR CODE",
                            subtitle: "Share your referral code",
                            systemIcon: "qrcode",
                            color: .xuraGold
                        ) { coordinator.push(.yourReferral) }
                    }

                    XuraCardButton(
                        title: "ABOUT THE PROGRAM",
                        subtitle: "How referrals work",
                        systemIcon: "info.circle.fill",
                        color: .xuraTextTertiary
                    ) { coordinator.push(.infoReferral) }
                }
                .padding(.bottom, 40)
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
                Text("REFERRALS").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

#Preview {
    NavigationStack { ReferralView().environment(AppCoordinator()) }
}
