import SwiftUI

struct SplashView: View {
    var onFinished: () -> Void

    @State private var scale:   CGFloat = 0.01
    @State private var opacity: Double  = 0.0

    var body: some View {
        Color.xuraBlack
            .ignoresSafeArea()
            .overlay {
                // Logo + text animate as ONE unit → no sequential appearance
                Image("XuraLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 260)
                .scaleEffect(scale)
                .opacity(opacity)
            }
        .onAppear { animate() }
    }

    private func animate() {
        scale   = 0.01
        opacity = 0.0
        // Delay one tick so reset is committed before animation starts
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
            withAnimation(.easeIn(duration: 0.06))           { opacity = 1.0 }
            withAnimation(.spring(response: 0.52, dampingFraction: 0.52)) { scale = 1.0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            onFinished()
        }
    }
}

#Preview {
    SplashView(onFinished: {})
}
