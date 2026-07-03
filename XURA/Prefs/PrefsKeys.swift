import Foundation

enum PrefsKeys {
    static let passwordHash     = "xura_password_hash"
    static let passwordSalt     = "xura_password_salt"
    static let encryptedSeed    = "xura_encrypted_seed"
    static let encryptedSeedKey = "xura_encrypted_seed_key"
    static let biometricEnabled = "xura_biometric_enabled"
    static let lockTimeout      = "xura_lock_timeout"
    static let soundEnabled     = "xura_sound_enabled"
    static let gameMode         = "xura_game_mode"
    static let locale           = "xura_locale"
    static let referralCode     = "xura_referral"
    static let onboardingSeen   = "xura_onboarding_seen"
    static let betInputStyle    = "xura_bet_input_style"
    static let betTimeout       = "xura_bet_timeout"
    static let isMainnet        = "xura_is_mainnet"
    static let walletAddress    = "xura_wallet_address"
    static let referredBy          = "xura_referred_by"
    static let animationsEnabled   = "xura_animations_enabled"
    static let trialBalance        = "xura_trial_balance"
    static let trialStartAmount    = "xura_trial_start_amount"
    static let customGameServer    = "xura_custom_game_server"
}
