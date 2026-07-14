import SwiftUI

struct RestoreWalletView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var seedInput   = ""
    @State private var isRestoring = false
    @State private var error       = ""
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Text("RESTORE WALLET")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.top, 24)
                    .padding(.bottom, 8)

                Text("Enter your sEd… seed phrase to restore access to your wallet")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)

                Spacer()

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $seedInput)
                        .font(.montserrat(13))
                        .foregroundColor(.xuraGold)
                        .scrollContentBackground(.hidden)
                        .background(Color.xuraCard)
                        .focused($focused)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .disabled(isRestoring)
                    if seedInput.isEmpty {
                        Text(verbatim: "sEdTM1uX8pu2do5XvTnutH6HsouMaM2")
                            .font(.montserrat(13))
                            .foregroundColor(.xuraTextTertiary.opacity(0.45))
                            .allowsHitTesting(false)
                            .padding(.horizontal, 5)
                            .padding(.top, 8)
                    }
                }
                .padding(12)
                .frame(height: 100)
                .xuraActionCard(border: inputBorderColor)
                .padding(.horizontal, 24)

                if !error.isEmpty {
                    Text(error)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                        .padding(.top, 12)
                }

                Spacer()

                VStack(spacing: 12) {
                    Button(action: restore) {
                        HStack(spacing: 10) {
                            if isRestoring {
                                ProgressView().tint(.xuraBlack).scaleEffect(0.85)
                            } else {
                                Image(systemName: "arrow.counterclockwise.circle.fill")
                            }
                            Text(isRestoring ? "RESTORING…" : "RESTORE WALLET")
                                .font(.xuraCardTitle)
                        }
                        .foregroundColor(.xuraBlack)
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(trimmedSeed.isEmpty || isRestoring ? Color.xuraGlassFill : Color.xuraGold)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .disabled(trimmedSeed.isEmpty || isRestoring)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.2), value: isRestoring)

                    Button { coordinator.pop() } label: {
                        Text("Back")
                            .font(.xuraBody)
                            .foregroundColor(.xuraTextTertiary)
                    }
                    .disabled(isRestoring)
                }
                .padding(.bottom, 32)
            }

            // Full-screen loading overlay so user knows it's working
            if isRestoring {
                Color.xuraBlack.opacity(0.7).ignoresSafeArea()
                VStack(spacing: 20) {
                    ProgressView()
                        .tint(.xuraGold)
                        .scaleEffect(1.6)
                    Text("Restoring wallet…")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraGold)
                    Text("This may take a few seconds")
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { focused = true }
    }

    private var trimmedSeed: String {
        seedInput.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var inputBorderColor: Color {
        if trimmedSeed.isEmpty { return .xuraGlassBorder }
        return trimmedSeed.hasPrefix("sEd") ? .xuraGold : .xuraError
    }

    private func restore() {
        focused = false
        let seed = trimmedSeed
        guard !seed.isEmpty else { return }
        isRestoring = true
        error = ""
        Task {
            do {
                let wallet = try XRPWallet.restore(from: seed)
                guard let hash = KeychainHelper.passwordHash else {
                    error = "Password not set — set a password first"
                    isRestoring = false
                    return
                }
                try SeedStorage.save(wallet: wallet, password: hash)
                coordinator.push(.setupReferral)
            } catch XRPWallet.WalletError.invalidSeed {
                error = "Invalid seed phrase. Make sure you entered it correctly (should start with sEd…)"
                isRestoring = false
            } catch {
                self.error = "Restore failed: \(error.localizedDescription)"
                isRestoring = false
            }
        }
    }
}

#Preview {
    NavigationStack {
        RestoreWalletView()
            .environment(AppCoordinator())
    }
}
