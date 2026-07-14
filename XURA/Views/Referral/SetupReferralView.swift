import SwiftUI

struct SetupReferralView: View {
    var onComplete: () -> Void

    @State private var code      = ""
    @State private var activated = false
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 0) {
                XuraLogo()
                    .padding(.top, 24)
                    .padding(.bottom, 24)

                Text("REFERRAL CODE")
                    .font(.xuraScreenTitle)
                    .foregroundColor(.xuraTextPrimary)
                    .padding(.bottom, 8)

                Text("If a friend referred you, enter their code.\nYou can skip this step.")
                    .font(.xuraBody)
                    .foregroundColor(.xuraTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.bottom, 40)

                Spacer()

                TextField("", text: $code, prompt:
                    Text(verbatim: "1234567")
                        .foregroundColor(.xuraTextTertiary)
                )
                    .font(.montserrat(13, weight: .bold))
                    .foregroundColor(.xuraGold)
                    .multilineTextAlignment(.center)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.numberPad)
                    .focused($focused)
                    .padding(16)
                    .xuraActionCard(border: trimmedCode.isEmpty ? .xuraGlassBorder : .xuraGold)
                    .padding(.horizontal, 24)
                    .animation(.easeInOut(duration: 0.2), value: trimmedCode.isEmpty)

                Spacer()

                VStack(spacing: 12) {
                    if !trimmedCode.isEmpty {
                        Button { activate() } label: {
                            HStack(spacing: 10) {
                                Image(systemName: activated ? "checkmark.circle.fill" : "link")
                                Text(activated ? "ACTIVATED!" : "ACTIVATE CODE")
                                    .font(.xuraCardTitle)
                            }
                            .foregroundColor(.xuraBlack)
                            .frame(height: 56).frame(maxWidth: .infinity)
                            .background(activated ? Color.xuraSuccess : Color.xuraGold)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                        }
                        .disabled(activated)
                        .padding(.horizontal, 24)
                        .animation(.easeInOut(duration: 0.2), value: activated)
                    }

                    Button { onComplete() } label: {
                        Text(trimmedCode.isEmpty ? "SKIP" : "Continue without code")
                            .font(.xuraBody)
                            .foregroundColor(.xuraTextTertiary)
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            focused = true
            // Pre-fill if a code is already saved
            if let existing = UserPrefs.referredBy { code = existing }
        }
    }

    private var trimmedCode: String {
        code.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func activate() {
        focused = false
        UserPrefs.referredBy = trimmedCode
        withAnimation { activated = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            onComplete()
        }
    }
}

#Preview {
    NavigationStack {
        SetupReferralView { }
    }
}
