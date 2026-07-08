import Foundation

struct UserPrefs {
    static var onboardingSeen: Bool {
        get { UserDefaults.standard.bool(forKey: PrefsKeys.onboardingSeen) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.onboardingSeen) }
    }

    static var soundEnabled: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.soundEnabled) == nil
              ? true
              : UserDefaults.standard.bool(forKey: PrefsKeys.soundEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.soundEnabled) }
    }

    static var biometricEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: PrefsKeys.biometricEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.biometricEnabled) }
    }

    // false = TRIAL, true = LIVE
    static var isLiveMode: Bool {
        get { UserDefaults.standard.bool(forKey: PrefsKeys.gameMode) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.gameMode) }
    }

    static var isMainnet: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.isMainnet) == nil
              ? true
              : UserDefaults.standard.bool(forKey: PrefsKeys.isMainnet) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.isMainnet) }
    }

    // seconds: 30, 60, 120, 300, 900
    static var lockTimeout: Int {
        get { let v = UserDefaults.standard.integer(forKey: PrefsKeys.lockTimeout); return v == 0 ? 120 : v }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.lockTimeout) }
    }

    // seconds: 60, 120, 180, 300
    static var betTimeout: Int {
        get { let v = UserDefaults.standard.integer(forKey: PrefsKeys.betTimeout); return v == 0 ? 120 : v }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.betTimeout) }
    }

    // "chips" or "slider"
    static var betInputStyle: String {
        get { UserDefaults.standard.string(forKey: PrefsKeys.betInputStyle) ?? "chips" }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.betInputStyle) }
    }

    static var locale: String {
        get { UserDefaults.standard.string(forKey: PrefsKeys.locale) ?? "en" }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.locale) }
    }

    static var walletAddress: String? {
        get { UserDefaults.standard.string(forKey: PrefsKeys.walletAddress) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.walletAddress) }
    }

    static var referredBy: String? {
        get { UserDefaults.standard.string(forKey: PrefsKeys.referredBy) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.referredBy) }
    }

    // Starting amount options (XRP): chosen in settings, default 10 000
    static let trialAmountOptions: [Double] = [1_000, 5_000, 10_000, 50_000, 100_000]

    static var trialStartAmount: Double {
        get {
            UserDefaults.standard.object(forKey: PrefsKeys.trialStartAmount) == nil
                ? 10_000
                : UserDefaults.standard.double(forKey: PrefsKeys.trialStartAmount)
        }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.trialStartAmount) }
    }

    static var trialBalance: Double {
        get {
            UserDefaults.standard.object(forKey: PrefsKeys.trialBalance) == nil
                ? 10_000
                : UserDefaults.standard.double(forKey: PrefsKeys.trialBalance)
        }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.trialBalance) }
    }

    static var animationsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.animationsEnabled) == nil
              ? true
              : UserDefaults.standard.bool(forKey: PrefsKeys.animationsEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.animationsEnabled) }
    }

    // Referral code assigned by the server (RLT:REF:CODE:{code}).
    // Defaults to "0" (no referral) until the player registers as a referral.
    static var referralCode: String {
        get { UserDefaults.standard.string(forKey: PrefsKeys.referralCode) ?? "0" }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.referralCode) }
    }

    // Custom game server address — overrides NetworkConfig defaults when set in dev mode.
    static var customGameServer: String? {
        get { UserDefaults.standard.string(forKey: PrefsKeys.customGameServer) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.customGameServer) }
    }

    static var confirmSendWallet: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.confirmSendWallet) == nil
              ? true
              : UserDefaults.standard.bool(forKey: PrefsKeys.confirmSendWallet) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.confirmSendWallet) }
    }

    // seconds: 5, 10, 15, 30 — how long before auto-return on result screens
    static var resultCountdown: Int {
        get { let v = UserDefaults.standard.integer(forKey: PrefsKeys.resultCountdown); return v == 0 ? 10 : v }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.resultCountdown) }
    }

    static var confirmBetGame: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.confirmBetGame) == nil
              ? false
              : UserDefaults.standard.bool(forKey: PrefsKeys.confirmBetGame) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.confirmBetGame) }
    }

    static var hapticsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: PrefsKeys.hapticsEnabled) == nil
              ? true
              : UserDefaults.standard.bool(forKey: PrefsKeys.hapticsEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.hapticsEnabled) }
    }

    // 0.5 = SOFT · 0.75 = NORMAL · 1.0 = STRONG (default)
    static var hapticsIntensity: Double {
        get { UserDefaults.standard.object(forKey: PrefsKeys.hapticsIntensity) == nil
              ? 1.0
              : UserDefaults.standard.double(forKey: PrefsKeys.hapticsIntensity) }
        set { UserDefaults.standard.set(newValue, forKey: PrefsKeys.hapticsIntensity) }
    }
}
