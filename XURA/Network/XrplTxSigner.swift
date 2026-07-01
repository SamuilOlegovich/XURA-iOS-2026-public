import Foundation
import CryptoKit

// Signs and encodes XRPL Payment transactions using canonical binary serialization.
// Supports ed25519 keys (XRP sEd... seeds).
struct XrplTxSigner {

    struct PaymentParams {
        let wallet:             XRPWallet
        let destination:        String
        let destinationTag:     UInt32?
        let amountDrops:        UInt64
        let feeDrops:           UInt64
        let sequence:           UInt32
        let lastLedgerSequence: UInt32
        let memoData:           Data?   // raw bytes of memo content
        let memoType:           Data?   // raw bytes of MIME type (e.g. Data("text/plain".utf8))
    }

    enum SignError: Error, LocalizedError {
        case invalidAddress
        case signingFailed(Error)
        var errorDescription: String? {
            switch self {
            case .invalidAddress:       return "Invalid XRP address"
            case .signingFailed(let e): return "Signing failed: \(e.localizedDescription)"
            }
        }
    }

    // Returns uppercase hex-encoded signed transaction blob, ready for `submit`.
    static func sign(_ p: PaymentParams) throws -> String {
        let txForSig = try encodeTx(p, signature: nil)

        // XRPL single-sign prefix (STX\x00)
        var sigInput = Data([0x53, 0x54, 0x58, 0x00])
        sigInput.append(txForSig)

        let sig: Data
        do { sig = try p.wallet.sign(sigInput) }
        catch { throw SignError.signingFailed(error) }

        return try encodeTx(p, signature: sig).xrplHex
    }

    // MARK: - XRPL canonical binary encoder (field order: type_code ASC, field_code ASC)

    private static func encodeTx(_ p: PaymentParams, signature: Data?) throws -> Data {
        var buf = Data()

        // ── UInt16 (typecode 1) ──────────────────────────────────────────────
        buf.xrplFID(1, 2);  buf.xrplU16(0)              // TransactionType = Payment

        // ── UInt32 (typecode 2) ──────────────────────────────────────────────
        buf.xrplFID(2, 2);  buf.xrplU32(0)              // Flags = 0
        buf.xrplFID(2, 4);  buf.xrplU32(p.sequence)     // Sequence
        if let tag = p.destinationTag {
            buf.xrplFID(2, 14); buf.xrplU32(tag)        // DestinationTag
        }
        buf.xrplFID(2, 27); buf.xrplU32(p.lastLedgerSequence)   // LastLedgerSequence

        // ── Amount (typecode 6) ──────────────────────────────────────────────
        buf.xrplFID(6, 1);  buf.xrplXRP(p.amountDrops)  // Amount
        buf.xrplFID(6, 8);  buf.xrplXRP(p.feeDrops)     // Fee

        // ── Blob (typecode 7) ────────────────────────────────────────────────
        let pubKey = Data(hexString: p.wallet.publicKeyHex) ?? Data()
        buf.xrplFID(7, 3);  buf.xrplBlob(pubKey)         // SigningPubKey (33 bytes: 0xED + ed25519 pubkey)
        if let sig = signature {
            buf.xrplFID(7, 4); buf.xrplBlob(sig)         // TxnSignature (omitted during signing pass)
        }

        // ── Account (typecode 8) ─────────────────────────────────────────────
        buf.xrplFID(8, 1);  buf.xrplAccount(try accountID(p.wallet.address))   // Account
        buf.xrplFID(8, 3);  buf.xrplAccount(try accountID(p.destination))      // Destination

        // ── STArray (typecode 15) ────────────────────────────────────────────
        if let memoData = p.memoData {
            buf.xrplFID(15, 9)                   // Memos STArray open
            buf.xrplFID(14, 10)                  // Memo STObject open
            if let memoType = p.memoType {
                buf.xrplFID(7, 12); buf.xrplBlob(memoType)  // MemoType
            }
            buf.xrplFID(7, 13); buf.xrplBlob(memoData)      // MemoData
            buf.append(0xE1)                      // end STObject
            buf.append(0xF1)                      // end STArray
        }

        return buf
    }

    // Decode XRP classic address → 20-byte account ID
    private static func accountID(_ address: String) throws -> Data {
        guard let decoded = try? Base58.decode(address), decoded.count == 21 else {
            throw SignError.invalidAddress
        }
        return Data(decoded.dropFirst(1))
    }
}

// MARK: - XRPL binary encoding helpers

private extension Data {

    // Field ID: 1 byte when both type & field fit in a nibble (< 16), else 2-3 bytes.
    mutating func xrplFID(_ t: Int, _ f: Int) {
        if t < 16 && f < 16 {
            append(UInt8((t << 4) | f))
        } else if t < 16 && f >= 16 {
            append(UInt8(t << 4))
            append(UInt8(f))
        } else if t >= 16 && f < 16 {
            append(UInt8(f))
            append(UInt8(t))
        } else {
            append(0x00)
            append(UInt8(t))
            append(UInt8(f))
        }
    }

    mutating func xrplU16(_ v: UInt16) {
        append(UInt8((v >> 8) & 0xFF))
        append(UInt8(v & 0xFF))
    }

    mutating func xrplU32(_ v: UInt32) {
        append(UInt8((v >> 24) & 0xFF))
        append(UInt8((v >> 16) & 0xFF))
        append(UInt8((v >> 8)  & 0xFF))
        append(UInt8(v         & 0xFF))
    }

    // XRP Amount: 8 bytes, bit63=0 (XRP), bit62=1 (positive), bits0-61=drops
    mutating func xrplXRP(_ drops: UInt64) {
        let v: UInt64 = 0x4000_0000_0000_0000 | drops
        append(UInt8((v >> 56) & 0xFF))
        append(UInt8((v >> 48) & 0xFF))
        append(UInt8((v >> 40) & 0xFF))
        append(UInt8((v >> 32) & 0xFF))
        append(UInt8((v >> 24) & 0xFF))
        append(UInt8((v >> 16) & 0xFF))
        append(UInt8((v >> 8)  & 0xFF))
        append(UInt8(v         & 0xFF))
    }

    // Variable-length Blob: 1-2 byte length prefix + raw bytes
    mutating func xrplBlob(_ bytes: Data) {
        let n = bytes.count
        if n <= 192 {
            append(UInt8(n))
        } else if n <= 12480 {
            let adj = n - 193
            append(UInt8(193 + adj / 256))
            append(UInt8(adj % 256))
        }
        append(contentsOf: bytes)
    }

    // Account: 0x14 + 20-byte account ID
    mutating func xrplAccount(_ id: Data) {
        append(0x14)
        append(contentsOf: id)
    }
}

extension Data {
    var xrplHex: String { map { String(format: "%02X", $0) }.joined() }
}
