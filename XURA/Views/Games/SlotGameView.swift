import SwiftUI

struct SlotGameView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var pulse: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                // Animated slot icon
                SlotMachineIcon()
                    .scaleEffect(2.4)
                    .scaleEffect(pulse)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                            pulse = 1.08
                        }
                    }

                VStack(spacing: 12) {
                    Text("SLOT MACHINE")
                        .font(.xuraScreenTitle)
                        .foregroundColor(.xuraTextPrimary)

                    Text("Coming soon")
                        .font(.xuraCardTitle)
                        .foregroundColor(Color.purple.opacity(0.85))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(Color.purple.opacity(0.12))
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(Color.purple.opacity(0.4), lineWidth: 1))

                    Text("One-armed bandit with on-chain payouts.\nStay tuned.")
                        .font(.xuraBody)
                        .foregroundColor(.xuraTextTertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                Spacer()

                Button { coordinator.pop() } label: {
                    Text("BACK")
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
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("SLOT MACHINE").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
        }
    }
}

#Preview {
    NavigationStack { SlotGameView().environment(AppCoordinator()) }
}
