import SwiftUI

private struct OnboardingPage {
    let icon: String
    let title: String
    let body: String
    let color: Color
}

private let pages: [OnboardingPage] = [
    .init(icon: "wallet.bifold.fill",
          title: "XRP WALLET",
          body: "Store, send and receive XRP directly on the XRPL blockchain.",
          color: .xuraCyan),
    .init(icon: "gamecontroller.fill",
          title: "PLAY GAMES",
          body: "Guess the Color, the Number or spin the Roulette — all on-chain.",
          color: .xuraPink),
    .init(icon: "person.2.fill",
          title: "REFERRAL SYSTEM",
          body: "Invite friends and earn rewards when they play.",
          color: .xuraGold),
    .init(icon: "lock.shield.fill",
          title: "SECURE BY DEFAULT",
          body: "Password + biometrics + AES-256 encryption. Your keys, your coins.",
          color: .xuraSuccess)
]

struct OnboardingView: View {
    var onDone: () -> Void

    @State private var currentPage = 0

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(pages.indices, id: \.self) { i in
                        pageView(pages[i])
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { i in
                        Circle()
                            .fill(i == currentPage ? Color.xuraCyan : Color.xuraGlassBorder)
                            .frame(width: i == currentPage ? 10 : 6, height: i == currentPage ? 10 : 6)
                            .animation(.spring(response: 0.3), value: currentPage)
                    }
                }
                .padding(.bottom, 24)

                Button(action: nextOrDone) {
                    Text(currentPage == pages.count - 1 ? "GET STARTED" : "NEXT")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(pages[currentPage].color)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .animation(.easeInOut(duration: 0.2), value: currentPage)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
    }

    @ViewBuilder
    private func pageView(_ page: OnboardingPage) -> some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: page.icon)
                .resizable()
                .scaledToFit()
                .frame(width: 96, height: 96)
                .foregroundColor(page.color)

            Text(page.title)
                .font(.xuraScreenTitle)
                .foregroundColor(.xuraTextPrimary)
                .multilineTextAlignment(.center)

            Text(page.body)
                .font(.xuraBody)
                .foregroundColor(.xuraTextTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
        }
    }

    private func nextOrDone() {
        if currentPage < pages.count - 1 {
            withAnimation { currentPage += 1 }
        } else {
            onDone()
        }
    }
}

#Preview {
    OnboardingView(onDone: {})
}
