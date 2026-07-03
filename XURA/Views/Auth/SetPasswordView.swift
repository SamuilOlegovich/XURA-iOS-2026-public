import SwiftUI

struct SetPasswordView: View {
    var onDone: () -> Void

    @State private var password  = ""
    @State private var confirm   = ""
    @State private var error     = ""
    @State private var submitted = false
    @State private var isVisible = false
    @FocusState private var focusedField: Field?

    private enum Field { case password, confirm }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                XuraLogo()
                    .padding(.bottom, 48)

                Text("SET PASSWORD")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                Text("Protect your wallet with a strong password")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 32)

                VStack(spacing: 12) {
                    ZStack {
                        if isVisible {
                            TextField("", text: $password,
                                      prompt: Text("New password").foregroundColor(.xuraTextTertiary))
                        } else {
                            SecureField("", text: $password,
                                        prompt: Text("New password").foregroundColor(.xuraTextTertiary))
                        }
                    }
                    .font(.montserrat(16))
                    .foregroundColor(.white)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .padding(.leading, 16)
                    .padding(.trailing, 48)
                    .frame(height: 56)
                    .xuraActionCard(border: password.count >= 6 ? .xuraCyan : .xuraGlassBorder)
                    .overlay(alignment: .trailing) {
                        Button { isVisible.toggle() } label: {
                            Image(systemName: isVisible ? "eye.slash" : "eye")
                                .foregroundColor(.xuraTextTertiary)
                                .padding(.trailing, 16)
                        }
                        .buttonStyle(.plain)
                    }
                    .focused($focusedField, equals: .password)
                    .onSubmit { focusedField = .confirm }

                    ZStack {
                        if isVisible {
                            TextField("", text: $confirm,
                                      prompt: Text("Confirm password").foregroundColor(.xuraTextTertiary))
                        } else {
                            SecureField("", text: $confirm,
                                        prompt: Text("Confirm password").foregroundColor(.xuraTextTertiary))
                        }
                    }
                    .font(.montserrat(16))
                    .foregroundColor(.white)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .padding(.leading, 16)
                    .padding(.trailing, 48)
                    .frame(height: 56)
                    .xuraActionCard(border: !confirm.isEmpty && confirm == password ? .xuraSuccess : .xuraGlassBorder)
                    .overlay(alignment: .trailing) {
                        Button { isVisible.toggle() } label: {
                            Image(systemName: isVisible ? "eye.slash" : "eye")
                                .foregroundColor(.xuraTextTertiary)
                                .padding(.trailing, 16)
                        }
                        .buttonStyle(.plain)
                    }
                    .focused($focusedField, equals: .confirm)
                    .onSubmit { trySet() }
                }
                .padding(.horizontal, 24)

                if !error.isEmpty && submitted {
                    Text(error)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                        .padding(.top, 12)
                }

                Spacer()

                Button(action: trySet) {
                    Text("SET PASSWORD")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(canProceed ? Color.xuraGold : Color.xuraGlassFill)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .disabled(!canProceed)
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
                .animation(.easeInOut(duration: 0.2), value: canProceed)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear { focusedField = .password }
    }

    private var canProceed: Bool {
        password.count >= 6 && password == confirm
    }

    private func trySet() {
        submitted = true
        guard password.count >= 6 else { error = "Password must be at least 6 characters"; return }
        guard password == confirm  else { error = "Passwords do not match"; return }
        PasswordCipher.setPassword(password)
        onDone()
    }
}

#Preview {
    SetPasswordView(onDone: {})
}
