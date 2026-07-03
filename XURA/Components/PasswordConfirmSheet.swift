import SwiftUI

struct PasswordConfirmSheet: View {
    let title:     String
    let message:   String
    var onConfirm: () -> Void
    var onCancel:  () -> Void

    @State private var password    = ""
    @State private var isVisible   = false
    @State private var errorMsg    = ""
    @State private var shakeOffset: CGFloat = 0
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button("CANCEL") { onCancel() }
                        .font(.montserrat(13))
                        .foregroundColor(.xuraTextTertiary)
                    Spacer()
                    Text(title)
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraTextPrimary)
                    Spacer()
                    Text("CANCEL").opacity(0).font(.montserrat(13))
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 24)

                ZStack {
                    Circle().fill(Color.xuraCyan.opacity(0.10)).frame(width: 72, height: 72)
                    Image(systemName: "lock.fill")
                        .resizable().scaledToFit()
                        .frame(width: 26)
                        .foregroundColor(.xuraCyan)
                }
                .padding(.bottom, 20)

                Text(message)
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 28)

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
                    Button { isVisible.toggle() } label: {
                        Image(systemName: isVisible ? "eye.slash" : "eye")
                            .foregroundColor(.xuraTextTertiary)
                            .padding(.trailing, 16)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .focused($focused)
                .onSubmit { tryConfirm() }
                .offset(x: shakeOffset)

                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                        .padding(.top, 10)
                }

                Spacer()

                Button(action: tryConfirm) {
                    Text("CONFIRM")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraBlack)
                        .frame(height: 56)
                        .frame(maxWidth: .infinity)
                        .background(password.isEmpty ? Color.xuraGlassFill : Color.xuraCyan)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .disabled(password.isEmpty)
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                .animation(.easeInOut(duration: 0.2), value: password.isEmpty)
            }
        }
        .onAppear { focused = true }
    }

    private func tryConfirm() {
        guard PasswordCipher.checkPassword(password) else {
            errorMsg = "Incorrect password"
            shake()
            password = ""
            return
        }
        onConfirm()
    }

    private func shake() {
        withAnimation(.easeInOut(duration: 0.05).repeatCount(5, autoreverses: true)) {
            shakeOffset = 10
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { shakeOffset = 0 }
    }
}
