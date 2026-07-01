import Foundation
import CryptoKit

// Base58Check used by XRP Ledger (XRP alphabet, not Bitcoin)
struct Base58 {
    // XRP Ledger uses its own alphabet
    static let xrpAlphabet = "rpshnaf39wBUDNEGHJKLM4PQRST7VWXYZ2bcdeCg65jkm8oFqi1tuvAxyz"

    static func encode(_ payload: [UInt8], alphabet: String = xrpAlphabet) -> String {
        let check = checksum(payload)
        return encodeRaw(payload + check, alphabet: alphabet)
    }

    static func decode(_ string: String, alphabet: String = xrpAlphabet) throws -> [UInt8] {
        let raw = try decodeRaw(string, alphabet: alphabet)
        guard raw.count >= 4 else { throw Err.tooShort }
        let payload  = Array(raw.dropLast(4))
        let got      = Array(raw.suffix(4))
        guard got == checksum(payload) else { throw Err.badChecksum }
        return payload
    }

    // encode raw bytes without checksum
    static func encodeRaw(_ bytes: [UInt8], alphabet: String = xrpAlphabet) -> String {
        let alpha = Array(alphabet)
        var digits = [Int]()
        for byte in bytes {
            var carry = Int(byte)
            for i in digits.indices { carry += digits[i] * 256; digits[i] = carry % 58; carry /= 58 }
            while carry > 0 { digits.append(carry % 58); carry /= 58 }
        }
        let leadingZeros = bytes.prefix(while: { $0 == 0 }).count
        let result = String(repeating: String(alpha[0]), count: leadingZeros)
            + digits.reversed().map { String(alpha[$0]) }.joined()
        return result
    }

    static func decodeRaw(_ string: String, alphabet: String = xrpAlphabet) throws -> [UInt8] {
        let alpha = Array(alphabet)
        var bytes = [Int]()
        for char in string {
            guard let idx = alpha.firstIndex(of: char) else { throw Err.invalidCharacter }
            var carry = idx
            for i in bytes.indices { carry += bytes[i] * 58; bytes[i] = carry % 256; carry /= 256 }
            while carry > 0 { bytes.append(carry % 256); carry /= 256 }
        }
        let leadingZeros = string.prefix(while: { $0 == Character(String(alpha[0])) }).count
        return Array(repeating: 0, count: leadingZeros) + bytes.reversed().map { UInt8($0) }
    }

    private static func checksum(_ data: [UInt8]) -> [UInt8] {
        let h1 = SHA256.hash(data: Data(data))
        let h2 = SHA256.hash(data: Data(h1))
        return Array(h2.prefix(4))
    }

    enum Err: Error { case invalidCharacter, tooShort, badChecksum }
}
