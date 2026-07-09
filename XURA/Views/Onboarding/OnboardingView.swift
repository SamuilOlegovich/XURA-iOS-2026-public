import SwiftUI

// MARK: - Data

private enum AnimKind { case float, wiggle, pulse, heartbeat }

private struct OnboardingPage {
    let icon:  String
    let title: String
    let body:  String
    let color: Color
    let kind:  AnimKind
}

private let pages: [OnboardingPage] = [
    .init(icon: "wallet.bifold.fill",
          title: "XRP WALLET",
          body: "Store, send and receive XRP directly on the XRPL blockchain.",
          color: .xuraCyan,
          kind: .float),
    .init(icon: "gamecontroller.fill",
          title: "PLAY GAMES",
          body: "Guess the Color, the Number or spin the Roulette — all on-chain.",
          color: .xuraPink,
          kind: .wiggle),
    .init(icon: "person.2.fill",
          title: "REFERRAL SYSTEM",
          body: "Invite friends and earn rewards when they play.",
          color: .xuraGold,
          kind: .pulse),
    .init(icon: "lock.shield.fill",
          title: "SECURE BY DEFAULT",
          body: "Password + biometrics + AES-256 encryption. Your keys, your coins.",
          color: .xuraSuccess,
          kind: .heartbeat)
]

// MARK: - OnboardingView

struct OnboardingView: View {
    var onDone: () -> Void
    var startPage: Int = 0

    @State private var currentPage: Int

    init(startPage: Int = 0, onDone: @escaping () -> Void) {
        self.startPage = startPage
        self.onDone = onDone
        self._currentPage = State(initialValue: startPage)
    }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                TabView(selection: $currentPage) {
                    ForEach(pages.indices, id: \.self) { i in
                        pageView(pages[i], index: i)
                            .tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Navigation dots — color matches current page
                HStack(spacing: 8) {
                    ForEach(pages.indices, id: \.self) { i in
                        Circle()
                            .fill(i == currentPage ? pages[currentPage].color : Color.xuraGlassBorder)
                            .frame(width: i == currentPage ? 10 : 6,
                                   height: i == currentPage ? 10 : 6)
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
    private func pageView(_ page: OnboardingPage, index: Int) -> some View {
        VStack(spacing: 24) {
            Spacer()

            AnimatedPageIcon(page: page, isActive: index == currentPage)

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
        UiSoundPlayer.shared.play(.tap)
        if currentPage < pages.count - 1 {
            withAnimation { currentPage += 1 }
        } else {
            onDone()
        }
    }
}

// MARK: - Animated icon

private struct AnimatedPageIcon: View {
    let page: OnboardingPage
    let isActive: Bool

    // Pop-in
    @State private var pop:    CGFloat = 0.2
    // Idle — one var per animation kind to avoid modifier conflicts
    @State private var floatY: CGFloat = 0      // wallet: levitation offset
    @State private var wiggle: Double  = 0      // gamepad: rotation degrees
    @State private var pulseS: CGFloat = 1      // referral: scale breath
    @State private var heartS: CGFloat = 1      // security: scale heartbeat
    // Cancellation token for the delayed startIdle dispatch
    @State private var entryID: UUID   = UUID()

    var body: some View {
        Image(systemName: page.icon)
            .resizable()
            .scaledToFit()
            .frame(width: 96, height: 96)
            .foregroundColor(page.color)
            .offset(y: floatY)
            .rotationEffect(.degrees(wiggle))
            .scaleEffect(pulseS * heartS)
            .scaleEffect(pop)
            .onAppear {
                if isActive { startEntry() }
            }
            .onChange(of: isActive) { _, active in
                if active { startEntry() } else { cancelAndStop() }
            }
    }

    // MARK: Entry (pop-in → idle)

    private func startEntry() {
        let id = UUID()
        entryID = id
        resetIdle()                   // stop animations, but keep entryID intact
        pop = 0.2
        withAnimation(.spring(response: 0.48, dampingFraction: 0.55)) { pop = 1.0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            guard entryID == id else { return }   // swiped away before idle started
            startIdle()
        }
    }

    // MARK: Idle loops

    private func startIdle() {
        switch page.kind {

        case .float:
            // Wallet levitates gently up and down
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                floatY = -7
            }

        case .wiggle:
            // Gamepad shakes left ↔ right — set to -10° first so autoreverses covers full range
            wiggle = -10
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                withAnimation(.easeInOut(duration: 0.28).repeatForever(autoreverses: true)) {
                    wiggle = 10
                }
            }

        case .pulse:
            // Two people breathe together
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                pulseS = 1.1
            }

        case .heartbeat:
            // Lock pulses like a heartbeat — easeOut snap up, then slow release
            withAnimation(.easeOut(duration: 0.32).repeatForever(autoreverses: true)) {
                heartS = 1.16
            }
        }
    }

    // MARK: Stop

    // Called when page becomes inactive — invalidates any pending startIdle dispatch
    private func cancelAndStop() {
        entryID = UUID()
        resetIdle()
    }

    // Stops idle animations without touching entryID (safe to call from startEntry)
    private func resetIdle() {
        withAnimation(.easeOut(duration: 0.15)) {
            floatY = 0
            wiggle = 0
            pulseS = 1
            heartS = 1
        }
    }
}

#Preview {
    OnboardingView(onDone: {})
}
