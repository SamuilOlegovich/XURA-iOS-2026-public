import SwiftUI

struct XuraLogo: View {
    var size: CGFloat = 160
    /// Delay before pop-in starts. Use > 0 when other animations play first.
    var animationDelay: TimeInterval = 0.08

    init(size: CGFloat = 160, animationDelay: TimeInterval = 0.08) {
        self.size = size
        self.animationDelay = animationDelay
    }

    /// Legacy init used by SplashView and other call sites.
    init(iconSize: CGFloat, fontSize: CGFloat = 24, animationDelay: TimeInterval = 0.08) {
        self.size = iconSize * 2.1
        self.animationDelay = animationDelay
    }

    @State private var scale:   CGFloat = 0.01
    @State private var opacity: Double  = 0.0

    var body: some View {
        Image("XuraLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size)
            .scaleEffect(scale)
            .opacity(opacity)
            .onAppear  { scheduleAnimation() }
            .onDisappear { reset() }
    }

    private func reset() {
        scale   = 0.01
        opacity = 0.0
    }

    // Async delay guarantees the reset state is committed before animation starts.
    // Without it SwiftUI batches reset + animate in one frame and skips on repeat.
    private func scheduleAnimation() {
        guard UserPrefs.animationsEnabled else {
            scale   = 1.0
            opacity = 1.0
            return
        }
        reset()
        DispatchQueue.main.asyncAfter(deadline: .now() + animationDelay) {
            withAnimation(.easeIn(duration: 0.06)) { opacity = 1.0 }
            withAnimation(.spring(response: 0.52, dampingFraction: 0.52)) {
                scale = 1.0
            }
        }
    }
}

#Preview {
    ZStack {
        Color.xuraBlack.ignoresSafeArea()
        VStack(spacing: 40) {
            XuraLogo(size: 200)
            XuraLogo()
            XuraLogo(animationDelay: 0.5)
        }
    }
}
