import SwiftUI

extension Font {
    static func montserrat(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Montserrat-Regular", size: size).weight(weight)
    }

    static let xuraBalance     = montserrat(40, weight: .semibold)
    static let xuraHeroTitle   = montserrat(36, weight: .bold)
    static let xuraWinTitle    = montserrat(44, weight: .bold)
    static let xuraScreenTitle = montserrat(28, weight: .bold)
    static let xuraCardTitle   = montserrat(15, weight: .bold)
    static let xuraCardSub     = montserrat(11)
    static let xuraBody        = montserrat(14)
    static let xuraMicro       = montserrat(11)
}
