import SwiftUI

struct ChangePasswordView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var current   = ""
    @State private var newPass   = ""
    @State private var confirm   = ""
    @State private var errorMsg  = ""
    @State private var success   = false
    @State private var isSaving  = false
    @State private var isVisible = false
    @FocusState private var focused: Field?

    private enum Field { case current, new, confirm }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                Image(systemName: "key.fill")
                    .resizable().scaledToFit()
                    .frame(width: 48)
                    .foregroundColor(.xuraCyan)
                    .padding(.bottom, 20)

                Text("CHANGE PASSWORD")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                Text("Enter your current password to set a new one.")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 32)

                VStack(spacing: 12) {
                    passwordField("Current password", text: $current, field: .current, nextField: .new)
                    passwordField("New password", text: $newPass, field: .new, nextField: .confirm)
                    passwordField("Confirm new password", text: $confirm, field: .confirm, nextField: nil)
                }
                .padding(.horizontal, 24)

                if !errorMsg.isEmpty {
                    Text(errorMsg)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.top, 12)
                }

                if success {
                    Label("Password changed!", systemImage: "checkmark.circle.fill")
                        .font(.xuraBody)
                        .foregroundColor(.xuraSuccess)
                        .padding(.top, 12)
                }

                Spacer()

                Button { Task { await trySave() } } label: {
                    ZStack {
                        if isSaving {
                            ProgressView().tint(.xuraBlack)
                        } else {
                            Text("SAVE NEW PASSWORD")
                                .font(.xuraCardTitle)
                                .foregroundColor(.xuraBlack)
                        }
                    }
                    .frame(height: 56).frame(maxWidth: .infinity)
                    .background(canSave ? Color.xuraCyan : Color.xuraGlassFill)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                .disabled(!canSave || isSaving || success)
                .padding(.horizontal, 24)
                .animation(.easeInOut(duration: 0.2), value: canSave)
                .padding(.bottom, 32)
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
                Text("CHANGE PASSWORD").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
        .onTapGesture { focused = nil }
    }

    @ViewBuilder
    private func passwordField(_ placeholder: String, text: Binding<String>,
                                field: Field, nextField: Field?) -> some View {
        let isValid: Bool = {
            switch field {
            case .current: return text.wrappedValue.count >= 1
            case .new:     return text.wrappedValue.count >= 6
            case .confirm: return !text.wrappedValue.isEmpty && text.wrappedValue == newPass
            }
        }()

        ZStack {
            if isVisible {
                TextField("", text: text,
                          prompt: Text(placeholder).foregroundColor(.xuraTextTertiary))
            } else {
                SecureField("", text: text,
                            prompt: Text(placeholder).foregroundColor(.xuraTextTertiary))
            }
        }
        .font(.montserrat(16))
        .foregroundColor(.white)
        .keyboardType(.numberPad)
        .multilineTextAlignment(.center)
        .padding(.leading, 16)
        .padding(.trailing, 48)
        .frame(height: 56)
        .xuraActionCard(border: text.wrappedValue.isEmpty ? .xuraGlassBorder
                        : (isValid ? .xuraCyan : .xuraError))
        .overlay(alignment: .trailing) {
            Button { isVisible.toggle() } label: {
                Image(systemName: isVisible ? "eye.slash" : "eye")
                    .foregroundColor(.xuraTextTertiary)
                    .padding(.trailing, 16)
            }
            .buttonStyle(.plain)
        }
        .focused($focused, equals: field)
        .onSubmit {
            if let next = nextField { focused = next }
            else { Task { await trySave() } }
        }
    }

    private var canSave: Bool {
        current.count >= 1 && newPass.count >= 6 && newPass == confirm
    }

    private func trySave() async {
        focused   = nil
        errorMsg  = ""
        isSaving  = true

        // Verify current password
        guard PasswordCipher.checkPassword(current) else {
            errorMsg = "Current password is incorrect."
            isSaving = false
            return
        }

        guard newPass.count >= 6 else {
            errorMsg = "New password must be at least 6 characters."
            isSaving = false
            return
        }

        // Load wallet with current credentials
        guard let currentHash = KeychainHelper.passwordHash,
              let wallet = try? SeedStorage.load(password: currentHash) else {
            errorMsg = "Could not load wallet. Try locking and unlocking the app."
            isSaving = false
            return
        }

        // Update password hash + re-encrypt seed
        PasswordCipher.setPassword(newPass)
        guard let newHash = KeychainHelper.passwordHash else {
            errorMsg = "Failed to save new password."
            isSaving = false
            return
        }

        do {
            try SeedStorage.save(wallet: wallet, password: newHash)
            // Also reload wallet in coordinator
            coordinator.wallet = wallet
            withAnimation { success = true }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            coordinator.pop()
        } catch {
            errorMsg = "Failed to re-encrypt wallet: \(error.localizedDescription)"
        }

        isSaving = false
    }
}

#Preview {
    NavigationStack { ChangePasswordView().environment(AppCoordinator()) }
}
