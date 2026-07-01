import SwiftUI

struct XuraLogo: View {
    var size: CGFloat = 130

    // Legacy callers that pass iconSize/fontSize
    init(size: CGFloat = 130) { self.size = size }
    init(iconSize: CGFloat, fontSize: CGFloat = 24) { self.size = iconSize * 2.1 }

    var body: some View {
        Image("XuraLogo")
            .resizable()
            .scaledToFit()
            .frame(width: size)
    }
}

#Preview {
    ZStack {
        Color.xuraBlack
        VStack(spacing: 32) {
            XuraLogo(size: 180)
            XuraLogo()
            XuraLogo(iconSize: 56)
        }
    }
}
