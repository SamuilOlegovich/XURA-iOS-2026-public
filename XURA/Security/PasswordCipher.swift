import Foundation
import CommonCrypto

struct PasswordCipher {
    private static let iterations: UInt32 = 310_000
    private static let keyLength: Int = 32

    static func generateSalt() -> String {
        var bytes = [UInt8](repeating: 0, count: 16)
        SecRandomCopyBytes(kSecRandomDefault, 16, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    static func hashPassword(_ password: String, salt: String) -> String {
        let passwordBytes = Array(password.utf8)
        let saltBytes     = Array(salt.utf8)
        var derivedKey    = [UInt8](repeating: 0, count: keyLength)

        CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            password, passwordBytes.count,
            saltBytes, saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            iterations,
            &derivedKey, keyLength
        )

        return derivedKey.map { String(format: "%02x", $0) }.joined()
    }

    static func verify(_ input: String, hash: String, salt: String) -> Bool {
        hashPassword(input, salt: salt) == hash
    }

    static func setPassword(_ password: String) {
        let salt = generateSalt()
        let hash = hashPassword(password, salt: salt)
        KeychainHelper.save(hash, key: PrefsKeys.passwordHash)
        KeychainHelper.save(salt, key: PrefsKeys.passwordSalt)
    }

    static func checkPassword(_ input: String) -> Bool {
        guard let hash = KeychainHelper.passwordHash,
              let salt = KeychainHelper.passwordSalt else { return false }
        return verify(input, hash: hash, salt: salt)
    }
}
