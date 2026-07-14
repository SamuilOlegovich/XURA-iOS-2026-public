import SwiftUI

// Ask user to confirm 3 random characters from the seed to verify they saved it
struct VerifyWalletView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var enteredSeed = ""
    @State private var isVerified: Bool? = nil
    @State private var isSaving = false
    @State private var saveError = ""
    @FocusState private var focused: Bool

    private var preSeed: String { KeychainHelper.load("xura_preseed") ?? "" }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Text("VERIFY YOUR SEED")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.top, 24)
                    .padding(.bottom, 8)

                Text("Type your seed phrase to confirm you saved it")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)

                Spacer()

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $enteredSeed)
                        .font(.montserrat(13))
                        .foregroundColor(.xuraGold)
                        .scrollContentBackground(.hidden)
                        .background(Color.xuraCard)
                        .focused($focused)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    if enteredSeed.isEmpty {
                        Text(verbatim: "sEdTM1uX8pu2do5XvTnutH6HsouMaM2")
                            .font(.montserrat(13))
                            .foregroundColor(.xuraTextTertiary.opacity(0.45))
                            .allowsHitTesting(false)
                            .padding(.horizontal, 5)
                            .padding(.top, 8)
                    }
                }
                .padding(12)
                .frame(height: 120)
                .xuraActionCard(border: borderColor)
                .padding(.horizontal, 24)

                if let ok = isVerified {
                    HStack(spacing: 8) {
                        Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                        Text(ok ? "Seed matches!" : "Seed does not match. Check and try again.")
                            .font(.xuraMicro)
                    }
                    .foregroundColor(ok ? .xuraSuccess : .xuraError)
                    .padding(.top, 12)
                }

                if !saveError.isEmpty {
                    Text(saveError).font(.xuraMicro).foregroundColor(.xuraError).padding(.top, 8)
                }

                Spacer()

                VStack(spacing: 12) {
                    XuraCardButton(
                        title: isSaving ? "SAVING…" : "CONFIRM & SAVE",
                        subtitle: "Encrypt and store your wallet",
                        systemIcon: "lock.fill",
                        color: .xuraCyan
                    ) {
                        verify()
                    }
                    .disabled(enteredSeed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
                    .opacity(enteredSeed.isEmpty ? 0.5 : 1)

                    Button { coordinator.pop() } label: {
                        Text("Back")
                            .font(.xuraBody)
                            .foregroundColor(.xuraTextTertiary)
                    }
                }
                .padding(.bottom, 32)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { focused = true }
    }

    private var borderColor: Color {
        guard let ok = isVerified else { return .xuraGlassBorder }
        return ok ? .xuraSuccess : .xuraError
    }

    private func verify() {
        let input = enteredSeed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard input == preSeed else {
            withAnimation { isVerified = false }
            return
        }
        isVerified = true
        isSaving = true
        Task {
            do {
                let wallet = try XRPWallet.restore(from: preSeed)
                guard let hash = KeychainHelper.passwordHash,
                      let salt = KeychainHelper.passwordSalt else {
                    saveError = "Password not set — go back and set password first"
                    isSaving = false
                    return
                }
                _ = hash; _ = salt
                // We derive key from password hash directly as passphrase
                let pseudoPassword = hash
                try SeedStorage.save(wallet: wallet, password: pseudoPassword)
                KeychainHelper.delete("xura_preseed")
                coordinator.push(.setupReferral)
            } catch {
                saveError = "Failed to save wallet: \(error.localizedDescription)"
                isSaving = false
            }
        }
    }
}

#Preview {
    NavigationStack {
        VerifyWalletView()
            .environment(AppCoordinator())
    }
}
