import SwiftUI

struct CreateWalletView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var wallet: XRPWallet? = nil
    @State private var isGenerating = true
    @State private var error = ""
    @State private var copied = false
    @State private var seedRevealed = false

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if isGenerating {
                    Spacer()
                    ProgressView().tint(.xuraCyan).scaleEffect(1.5)
                    Text("Generating secure wallet…")
                        .font(.xuraBody).foregroundColor(.xuraTextTertiary)
                        .padding(.top, 16)
                    Spacer()
                } else if let w = wallet {
                    walletContent(w)
                } else {
                    errorView
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .task { await generate() }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var header: some View {
        Text("YOUR SEED PHRASE")
            .font(.xuraScreenTitle)
            .foregroundColor(.xuraTextPrimary)
            .padding(.top, 24)
            .padding(.bottom, 8)
        Text("Write it down and keep it safe.\nAnyone with this phrase can access your wallet.")
            .font(.xuraMicro)
            .foregroundColor(.xuraError)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
    }

    @ViewBuilder
    private func walletContent(_ w: XRPWallet) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                // Address card
                VStack(spacing: 6) {
                    Text("XRP ADDRESS")
                        .font(.xuraMicro).tracking(1.5).foregroundColor(.xuraTextTertiary)
                    Text(w.address)
                        .font(.montserrat(12, weight: .bold))
                        .foregroundColor(.xuraCyan)
                        .multilineTextAlignment(.center)
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .xuraActionCard(border: .xuraCyan)
                .padding(.horizontal, 24)

                // Seed card
                ZStack {
                    VStack(spacing: 8) {
                        Text("SEED PHRASE")
                            .font(.xuraMicro).tracking(1.5).foregroundColor(.xuraTextTertiary)
                        Text(w.seed)
                            .font(.montserrat(13, weight: .bold))
                            .foregroundColor(.xuraGold)
                            .multilineTextAlignment(.center)
                            .blur(radius: seedRevealed ? 0 : 8)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .xuraActionCard(border: .xuraGold)
                    .padding(.horizontal, 24)
                    .onTapGesture { withAnimation { seedRevealed = true } }

                    if !seedRevealed {
                        VStack(spacing: 6) {
                            Image(systemName: "eye.slash.fill")
                                .foregroundColor(.xuraGold)
                            Text("Tap to reveal")
                                .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
                        }
                    }
                }

                if seedRevealed {
                    // Copy button
                    Button {
                        UiSoundPlayer.shared.play(.copy)
                        UIPasteboard.general.string = w.seed
                        withAnimation { copied = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { copied = false }
                        }
                    } label: {
                        HStack {
                            Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc")
                            Text(copied ? "COPIED!" : "COPY SEED")
                                .font(.xuraCardTitle)
                        }
                        .foregroundColor(copied ? .xuraSuccess : .xuraTextTertiary)
                        .frame(height: 44)
                        .frame(maxWidth: .infinity)
                        .xuraGlassCard()
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut, value: copied)
                }

                warning

                if seedRevealed {
                    XuraCardButton(
                        title: "I'VE SAVED MY SEED",
                        subtitle: "Continue to verification",
                        systemIcon: "checkmark.shield.fill",
                        color: .xuraCyan
                    ) {
                        coordinator.push(.verifyWallet)
                    }
                }
            }
            .padding(.bottom, 32)
        }
    }

    @ViewBuilder
    private var warning: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.xuraWarning)
                .font(.system(size: 18))
            VStack(alignment: .leading, spacing: 4) {
                Text("NEVER SHARE YOUR SEED")
                    .font(.xuraCardTitle).foregroundColor(.xuraWarning)
                Text("XURA support will never ask for it. If you lose it, you lose access forever.")
                    .font(.xuraMicro).foregroundColor(.xuraTextTertiary)
            }
        }
        .padding(16)
        .xuraActionCard(border: .xuraWarning)
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private var errorView: some View {
        Spacer()
        VStack(spacing: 16) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 48)).foregroundColor(.xuraError)
            Text("Generation failed").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            Text(error).font(.xuraMicro).foregroundColor(.xuraError).multilineTextAlignment(.center)
            XuraCardButton(title: "RETRY", subtitle: "Try again",
                           systemIcon: "arrow.clockwise", color: .xuraCyan) {
                Task { await generate() }
            }
        }
        .padding(.horizontal, 24)
        Spacer()
    }

    // MARK: - Logic

    private func generate() async {
        isGenerating = true
        error = ""
        // Run off main thread
        let w = await Task.detached(priority: .userInitiated) { XRPWallet.generate() }.value
        wallet = w
        isGenerating = false

        // Save pre-seed to keychain for verify step
        KeychainHelper.save(w.seed, key: "xura_preseed")
    }
}

#Preview {
    NavigationStack {
        CreateWalletView()
            .environment(AppCoordinator())
    }
}
