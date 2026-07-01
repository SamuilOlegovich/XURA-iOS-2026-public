import Foundation
import CryptoKit

// XRP ed25519 wallet (matches Android xrpl4j Seed.ed25519Seed())
struct XRPWallet {
    let address:      String   // r... classic address
    let seed:         String   // sEd... base58check seed
    let publicKeyHex: String   // ED-prefixed hex (66 chars)

    // ed25519 seed version prefix → produces "sEd" in base58
    private static let seedVersion: [UInt8] = [0x01, 0xE1, 0x4B]
    // XRP classic address version prefix
    private static let addrVersion: [UInt8] = [0x00]

    // MARK: - Public API

    static func generate() -> XRPWallet {
        var raw = [UInt8](repeating: 0, count: 16)
        SecRandomCopyBytes(kSecRandomDefault, 16, &raw)
        return try! fromRaw(raw)
    }

    static func restore(from seedStr: String) throws -> XRPWallet {
        let payload = try Base58.decode(seedStr)
        guard payload.prefix(3).elementsEqual(seedVersion) else { throw WalletError.invalidSeed }
        let raw = Array(payload.dropFirst(3))
        guard raw.count == 16 else { throw WalletError.invalidSeed }
        return try fromRaw(raw)
    }

    // MARK: - Private

    private static func fromRaw(_ raw: [UInt8]) throws -> XRPWallet {
        // 1. Derive ed25519 private key: SHA512-Half of raw seed
        let sha512 = SHA512.hash(data: Data(raw))
        let privKeyBytes = Array(sha512.prefix(32))
        let privKey = try Curve25519.Signing.PrivateKey(rawRepresentation: Data(privKeyBytes))

        // 2. Public key with 0xED prefix (XRP convention)
        let pubBytes = [UInt8(0xED)] + privKey.publicKey.rawRepresentation

        // 3. AccountID = RIPEMD160(SHA256(pubkey))
        let sha256Bytes = Array(SHA256.hash(data: Data(pubBytes)))
        let accountID = RIPEMD160.hash(sha256Bytes)

        // 4. XRP address = Base58Check(0x00 + accountID)
        let address = Base58.encode(addrVersion + accountID)

        // 5. Seed = Base58Check(version + raw)
        let seed = Base58.encode(seedVersion + raw)

        return XRPWallet(
            address: address,
            seed: seed,
            publicKeyHex: pubBytes.map { String(format: "%02X", $0) }.joined()
        )
    }

    // MARK: - Signing helper (for future payment signing)
    func sign(_ data: Data) throws -> Data {
        let payload = try Base58.decode(seed)
        let raw = Array(payload.dropFirst(3))
        let sha512 = SHA512.hash(data: Data(raw))
        let privKey = try Curve25519.Signing.PrivateKey(rawRepresentation: Data(Array(sha512.prefix(32))))
        return try Data(privKey.signature(for: data))
    }

    enum WalletError: Error { case invalidSeed }
}
