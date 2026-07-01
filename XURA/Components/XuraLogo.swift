import SwiftUI

struct XuraLogo: View {
    var size: CGFloat = 130

    init(size: CGFloat = 130) { self.size = size }
    init(iconSize: CGFloat, fontSize: CGFloat = 24) { self.size = iconSize * 2.1 }

    // Animation states
    @State private var appeared  = false  // controls scale + opacity + mask
    @State private var shimmerX: CGFloat = -1.2  // sweeps left → right
    @State private var glowPulse = false  // repeating breathe
    @State private var logoScale: CGFloat = 0.75

    var body: some View {
        Image("XuraLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size)
            // Diagonal shimmer streak
            .overlay(shimmerLayer)
            // Circular mask reveal from center
            .mask(revealMask)
            .scaleEffect(logoScale)
            .opacity(appeared ? 1.0 : 0.0)
            // Layered glow: cyan core + pink halo
            .shadow(color: .xuraCyan.opacity(glowPulse ? 0.50 : 0.05),
                    radius: glowPulse ? 22 : 4)
            .shadow(color: .xuraPink.opacity(glowPulse ? 0.18 : 0.0),
                    radius: glowPulse ? 36 : 0, x: 6, y: 6)
            .shadow(color: .xuraGold.opacity(glowPulse ? 0.12 : 0.0),
                    radius: glowPulse ? 28 : 0, x: -4, y: 8)
            .onAppear { startAnimation() }
            .onDisappear { resetState() }
    }

    // MARK: - Mask: circle expands from centre

    private var revealMask: some View {
        Circle()
            .scaleEffect(appeared ? 4.0 : 0.01)
            .animation(.spring(response: 0.52, dampingFraction: 0.68), value: appeared)
    }

    // MARK: - Shimmer: bright diagonal streak sweeps once

    private var shimmerLayer: some View {
        LinearGradient(
            colors: [
                .clear,
                Color.white.opacity(0.60),
                Color.white.opacity(0.20),
                .clear
            ],
            startPoint: UnitPoint(x: shimmerX - 0.22, y: 0.10),
            endPoint:   UnitPoint(x: shimmerX + 0.22, y: 0.90)
        )
        .blendMode(.overlay)
    }

    // MARK: - Animation sequence

    private func resetState() {
        appeared   = false
        logoScale  = 0.75
        shimmerX   = -1.2
        glowPulse  = false
    }

    private func startAnimation() {
        resetState()

        // 1 · Spring pop-in: opacity + scale + mask radial reveal
        withAnimation(.spring(response: 0.50, dampingFraction: 0.70)) {
            appeared  = true
            logoScale = 1.0
        }

        // 2 · Shimmer streak sweeps L → R (starts after spring settles)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.40) {
            withAnimation(.easeInOut(duration: 0.68)) {
                shimmerX = 1.5
            }
        }

        // 3 · Glow breathes forever
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.90) {
            withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
    }
}

#Preview {
    ZStack {
        Color.xuraBlack.ignoresSafeArea()
        VStack(spacing: 40) {
            XuraLogo(size: 160)
            XuraLogo()
            XuraLogo(iconSize: 56)
        }
    }
}
