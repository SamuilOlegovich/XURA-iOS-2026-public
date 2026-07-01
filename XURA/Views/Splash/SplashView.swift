import SwiftUI

struct SplashView: View {
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0

    var onFinished: () -> Void

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()
            XuraLogo(iconSize: 72, fontSize: 32)
                .scaleEffect(scale)
                .opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.85, dampingFraction: 0.6)) {
                scale = 1
                opacity = 1
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                onFinished()
            }
        }
    }
}

#Preview {
    SplashView(onFinished: {})
}
