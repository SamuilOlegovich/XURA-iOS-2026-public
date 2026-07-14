import SwiftUI

struct YourReferralView: View {
    @Environment(AppCoordinator.self) private var coordinator
    @State private var copied = false

    private var code: String { UserPrefs.referralCode }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                // Code display
                VStack(spacing: 16) {
                    Text("YOUR REFERRAL CODE")
                        .font(.montserrat(11, weight: .bold))
                        .tracking(1.8)
                        .foregroundColor(.xuraTextTertiary)

                    Text(code)
                        .font(.montserrat(44, weight: .bold))
                        .foregroundColor(.xuraGold)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .padding(.horizontal, 24)
                        .frame(height: 80)
                        .frame(maxWidth: .infinity)
                        .xuraActionCard(border: .xuraGold)
                        .padding(.horizontal, 24)

                    Text("Share this code with other players.\nYou earn a reward every time they use it.")
                        .font(.xuraBody)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                Spacer()

                VStack(spacing: 12) {
                    // Share
                    ShareLink(item: "Use my XURA referral code: \(code)",
                              subject: Text("XURA Referral Code"),
                              message: Text("My referral code is \(code). Use it when placing bets on XURA!")) {
                        HStack {
                            Spacer()
                            Label("SHARE CODE", systemImage: "square.and.arrow.up")
                                .font(.xuraCardTitle)
                                .foregroundColor(.xuraCyan)
                            Spacer()
                        }
                        .frame(height: 56)
                        .xuraActionCard(border: .xuraCyan)
                        .padding(.horizontal, 24)
                    }
                    .buttonStyle(.plain)

                    // Copy
                    Button {
                        UiSoundPlayer.shared.play(.copy)
                        UIPasteboard.general.string = code
                        withAnimation(.easeInOut(duration: 0.2)) { copied = true }
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            withAnimation { copied = false }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label(copied ? "COPIED!" : "COPY CODE",
                                  systemImage: copied ? "checkmark.circle.fill" : "doc.on.doc.fill")
                                .font(.xuraCardTitle)
                                .foregroundColor(copied ? .xuraSuccess : .xuraTextTertiary)
                            Spacer()
                        }
                        .frame(height: 56)
                        .xuraGlassCard()
                        .padding(.horizontal, 24)
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.2), value: copied)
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
                Text("YOUR CODE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

#Preview {
    NavigationStack { YourReferralView().environment(AppCoordinator()) }
}
