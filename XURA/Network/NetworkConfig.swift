import Foundation

struct NetworkConfig {
    static let mainnetRpc = "https://s1.ripple.com:51234"
    static let mainnetWss = "wss://xrplcluster.com"
    static let testnetRpc = "https://s.altnet.rippletest.net:51234/"
    static let testnetWss = "wss://s.altnet.rippletest.net:51233"

    static let serverColorRoulette = "rGrEJZaBFYhPGuyM7NiJbJw2yXVB9vJHah"
    static let serverNumber        = "rfcMxSEz4JP8zj65LU5Nw9hKfpEaD6Ss9"

    static let xrpReserve: Decimal = 10
    static let minBet: Decimal     = 0.1
    static let maxBet: Decimal     = 100
    static let referralCost: Decimal    = 66
    static let referralRestore: Decimal = 13

    static var rpcUrl: String { UserPrefs.isMainnet ? mainnetRpc : testnetRpc }
    static var wssUrl: String { UserPrefs.isMainnet ? mainnetWss : testnetWss }
}
