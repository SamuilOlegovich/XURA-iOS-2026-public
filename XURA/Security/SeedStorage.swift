import Foundation
import CryptoKit

// AES-256-GCM seed encryption/decryption.
// The symmetric key itself is stored in Keychain.
struct SeedStorage {

    // MARK: - Save

    static func save(wallet: XRPWallet, password: String) throws {
        let key = deriveKey(from: password)
        let seedData = Data(wallet.seed.utf8)
        let sealed = try AES.GCM.seal(seedData, using: key)
        guard let combined = sealed.combined else { throw Err.sealFailed }
        KeychainHelper.save(combined.base64EncodedString(), key: PrefsKeys.encryptedSeed)
        UserPrefs.walletAddress = wallet.address
    }

    // MARK: - Load

    static func load(password: String) throws -> XRPWallet {
        guard let b64 = KeychainHelper.load(PrefsKeys.encryptedSeed),
              let combined = Data(base64Encoded: b64) else { throw Err.notFound }
        let key = deriveKey(from: password)
        let box = try AES.GCM.SealedBox(combined: combined)
        let plaintext = try AES.GCM.open(box, using: key)
        guard let seedStr = String(data: plaintext, encoding: .utf8) else { throw Err.decryptFailed }
        return try XRPWallet.restore(from: seedStr)
    }

    static func seedExists: Bool { KeychainHelper.load(PrefsKeys.encryptedSeed) != nil }

    // MARK: - Private

    private static func deriveKey(from password: String) -> SymmetricKey {
        // PBKDF2 via PasswordCipher produces deterministic 32-byte key from password
        let salt = KeychainHelper.passwordSalt ?? "xura_default_salt"
        let raw  = PasswordCipher.hashPassword(password, salt: salt)
        let keyBytes = raw.utf8.prefix(32)
        return SymmetricKey(data: Data(keyBytes))
    }

    enum Err: Error { case notFound, sealFailed, decryptFailed }
}
