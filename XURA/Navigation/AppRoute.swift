import Foundation

enum AppRoot {
    case splash
    case onboarding
    case setPassword
    case restoreOrCreate
    case enterPassword
    case main
}

enum AppRoute: Hashable {
    // Wallet setup flow
    case createWallet
    case verifyWallet
    case restoreWallet
    case changePassword

    // Wallet main
    case sendPayment
    case receivePayment
    case scanQR
    case transactionHistory

    // Onboarding post-setup
    case setupReferral

    // Games
    case selectGame
    case colorGame
    case numberGame
    case rouletteGame
    case slotGame
    case slotSpin(bet: Double)
    case win(message: String)
    case lost(message: String)
    case rulesColor
    case rulesNumber
    case rulesRoulette
    case rulesSlot

    // Referral
    case referral
    case becomeReferral
    case yourReferral
    case infoReferral

    // Settings
    case selectLanguage
    case infoMain
    case devSettings

    func hash(into hasher: inout Hasher) {
        switch self {
        case .win(let m):       hasher.combine("win");      hasher.combine(m)
        case .lost(let m):      hasher.combine("lost");     hasher.combine(m)
        case .slotSpin(let b):  hasher.combine("slotSpin"); hasher.combine(b)
        default:                hasher.combine(String(describing: self))
        }
    }

    static func == (lhs: AppRoute, rhs: AppRoute) -> Bool {
        lhs.hashValue == rhs.hashValue
    }
}
