import Foundation
import Security

struct KeychainHelper {
    static func save(_ value: String, key: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String:          kSecClassGenericPassword,
            kSecAttrAccount as String:    key,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            kSecValueData as String:      data
        ]
        SecItemDelete(query as CFDictionary)
        SecItemAdd(query as CFDictionary, nil)
    }

    static func load(_ key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(_ key: String) {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func deleteAll() {
        let keys = [
            PrefsKeys.passwordHash, PrefsKeys.passwordSalt,
            PrefsKeys.encryptedSeed, PrefsKeys.encryptedSeedKey
        ]
        keys.forEach { delete($0) }
    }

    static var passwordHash: String? { load(PrefsKeys.passwordHash) }
    static var passwordSalt: String? { load(PrefsKeys.passwordSalt) }
    static var seedExists: Bool      { load(PrefsKeys.encryptedSeed) != nil }
}
