import SwiftUI

struct EnterPasswordView: View {
    var onUnlock: () -> Void

    @State private var password = ""
    @State private var error = ""
    @State private var shakeOffset: CGFloat = 0
    @State private var isVisible = false
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                XuraLogo()
                    .padding(.bottom, 48)

                Text("ENTER PASSWORD")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 32)

                ZStack {
                    if isVisible {
                        TextField("", text: $password,
                                  prompt: Text("Password").foregroundColor(.xuraTextTertiary))
                    } else {
                        SecureField("", text: $password,
                                    prompt: Text("Password").foregroundColor(.xuraTextTertiary))
                    }
                }
                .font(.montserrat(16))
                .foregroundColor(.white)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.center)
                .padding(.leading, 16)
                .padding(.trailing, 48)
                .frame(height: 56)
                .xuraActionCard(border: .xuraGlassBorder)
                .overlay(alignment: .trailing) {
                    Button { UiSoundPlayer.shared.play(.tap); isVisible.toggle() } label: {
                        Image(systemName: isVisible ? "eye.slash" : "eye")
                            .foregroundColor(.xuraTextTertiary)
                            .padding(.trailing, 16)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .focused($focused)
                .onSubmit { tryUnlock() }
                .offset(x: shakeOffset)

                if !error.isEmpty {
                    Text(error)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                        .padding(.top, 12)
                }

                Spacer()

                VStack(spacing: 12) {
                    if UserPrefs.biometricEnabled && BiometricManager.isAvailable() {
                        Button(action: { UiSoundPlayer.shared.play(.tap); tryBiometric() }) {
                            HStack {
                                Image(systemName: "faceid")
                                Text("Use Face ID / Touch ID")
                                    .font(.xuraCardTitle)
                            }
                            .foregroundColor(.xuraCyan)
                            .frame(height: 56)
                            .frame(maxWidth: .infinity)
                            .xuraActionCard(border: .xuraCyan)
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 24)
                    }

                    Button(action: { UiSoundPlayer.shared.play(.tap); tryUnlock() }) {
                        Text("UNLOCK")
                            .font(.xuraCardTitle)
                            .foregroundColor(.xuraBlack)
                            .frame(height: 56)
                            .frame(maxWidth: .infinity)
                            .background(Color.xuraGold)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .interactiveDismissDisabled(true)
        .onAppear {
            focused = true
            if UserPrefs.biometricEnabled { tryBiometric() }
        }
    }

    private func tryUnlock() {
        if PasswordCipher.checkPassword(password) {
            onUnlock()
        } else {
            error = "Incorrect password"
            shake()
            password = ""
        }
    }

    private func tryBiometric() {
        BiometricManager.authenticate(
            reason: "Unlock XURA",
            onSuccess: { onUnlock() },
            onFallback: { focused = true },
            onError: { _ in }
        )
    }

    private func shake() {
        withAnimation(.easeInOut(duration: 0.05).repeatCount(5, autoreverses: true)) {
            shakeOffset = 10
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shakeOffset = 0 }
    }
}

#Preview {
    EnterPasswordView(onUnlock: {})
}
