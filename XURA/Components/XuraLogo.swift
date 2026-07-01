import SwiftUI

struct XuraLogo: View {
    var iconSize: CGFloat = 56
    var fontSize: CGFloat = 24

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                LinearGradient.xuraSignature
                    .mask(
                        Image(systemName: "xmark")
                            .resizable()
                            .scaledToFit()
                            .fontWeight(.black)
                    )
            }
            .frame(width: iconSize, height: iconSize)

            Text("XURA")
                .font(.montserrat(fontSize, weight: .bold))
                .tracking(fontSize * 0.15)
                .foregroundColor(.white)
        }
    }
}

#Preview {
    ZStack {
        Color.xuraBlack
        XuraLogo()
    }
}
