import Foundation

struct XrplAccountInfo {
    let balanceDrops: UInt64
    let sequence: UInt32
    var balanceXRP: Decimal { Decimal(balanceDrops) / 1_000_000 }
}

struct XrplTxRecord: Identifiable {
    let id: String          // = hash
    let hash: String
    let txType: String
    let account: String
    let destination: String?
    let amountDrops: UInt64?
    let feeDrops: UInt64
    let date: Date
    let result: String
    let memoData: String?
    let isIncoming: Bool
}

enum XrplError: Error, LocalizedError {
    case network(Error)
    case serverError(String)
    case decoding
    case accountNotFound

    var errorDescription: String? {
        switch self {
        case .network(let e):    return "Network: \(e.localizedDescription)"
        case .serverError(let s): return s
        case .decoding:          return "Failed to decode server response"
        case .accountNotFound:   return "Account not found on ledger"
        }
    }
}

struct XrplClient {

    // MARK: - account_info

    static func fetchAccountInfo(address: String) async throws -> XrplAccountInfo {
        let params: [[String: Any]] = [["account": address, "ledger_index": "current"]]
        let json = try await rpc("account_info", params: params)
        guard let result = json["result"] as? [String: Any] else { throw XrplError.decoding }

        if let err = result["error"] as? String, err == "actNotFound" {
            throw XrplError.accountNotFound
        }
        guard result["status"] as? String == "success",
              let acctData = result["account_data"] as? [String: Any],
              let balStr   = acctData["Balance"] as? String,
              let bal      = UInt64(balStr)
        else { throw XrplError.decoding }

        let seqInt = acctData["Sequence"] as? Int ?? 0
        return XrplAccountInfo(balanceDrops: bal, sequence: UInt32(seqInt))
    }

    static func fetchBalance(address: String) async throws -> Decimal {
        try await fetchAccountInfo(address: address).balanceXRP
    }

    // MARK: - fee

    static func fetchFee() async throws -> UInt64 {
        let json = try await rpc("fee", params: [[String: Any]()])
        guard let result = json["result"] as? [String: Any],
              let drops  = result["drops"]           as? [String: Any],
              let feeStr = drops["open_ledger_fee"]  as? String,
              let fee    = UInt64(feeStr)
        else { return 12 }
        return fee
    }

    // MARK: - ledger_current

    static func fetchCurrentLedgerIndex() async throws -> UInt32 {
        let json = try await rpc("ledger_current", params: [[String: Any]()])
        guard let result = json["result"] as? [String: Any],
              let idxInt = result["ledger_current_index"] as? Int
        else { return 0 }
        return UInt32(idxInt)
    }

    // MARK: - submit

    static func submit(txBlob: String) async throws -> String {
        let params: [[String: Any]] = [["tx_blob": txBlob]]
        let json = try await rpc("submit", params: params)
        guard let result = json["result"] as? [String: Any] else { throw XrplError.decoding }

        let engineResult = result["engine_result"] as? String ?? "unknown"
        guard engineResult == "tesSUCCESS" || engineResult.hasPrefix("ter") else {
            throw XrplError.serverError(engineResult)
        }
        let txJson = result["tx_json"] as? [String: Any]
        return txJson?["hash"] as? String ?? engineResult
    }

    // MARK: - account_tx

    static func fetchTransactions(address: String, limit: Int = 20) async throws -> [XrplTxRecord] {
        let params: [[String: Any]] = [[
            "account": address, "limit": limit,
            "ledger_index_min": -1, "ledger_index_max": -1
        ]]
        let json = try await rpc("account_tx", params: params)
        guard let result = json["result"] as? [String: Any],
              let txList  = result["transactions"] as? [[String: Any]]
        else { return [] }

        let xrplEpoch: Double = 946_684_800
        var records: [XrplTxRecord] = []

        for entry in txList {
            guard let tx   = entry["tx"]   as? [String: Any],
                  let meta = entry["meta"] as? [String: Any]
            else { continue }

            let hash        = tx["hash"]            as? String ?? ""
            let txType      = tx["TransactionType"] as? String ?? ""
            let account     = tx["Account"]         as? String ?? ""
            let feeStr      = tx["Fee"]             as? String ?? "0"
            let dateNum     = tx["date"]            as? Double ?? 0
            let txResult    = meta["TransactionResult"] as? String ?? ""
            let destination = tx["Destination"]    as? String
            let amtDrops: UInt64? = (tx["Amount"] as? String).flatMap(UInt64.init)
            let feeDrops    = UInt64(feeStr) ?? 0
            let date        = Date(timeIntervalSince1970: dateNum + xrplEpoch)

            var memoData: String?
            if let memos   = tx["Memos"]   as? [[String: Any]],
               let first   = memos.first,
               let memoObj = first["Memo"] as? [String: Any],
               let hexStr  = memoObj["MemoData"] as? String,
               let raw     = Data(hexString: hexStr) {
                memoData = String(data: raw, encoding: .utf8)
            }

            records.append(XrplTxRecord(
                id: hash, hash: hash, txType: txType, account: account,
                destination: destination, amountDrops: amtDrops,
                feeDrops: feeDrops, date: date, result: txResult,
                memoData: memoData,
                isIncoming: destination == address && account != address
            ))
        }
        return records
    }

    // MARK: - Private

    private static func rpc(_ method: String, params: [[String: Any]]) async throws -> [String: Any] {
        guard let url = URL(string: NetworkConfig.rpcUrl) else { throw XrplError.decoding }
        var req        = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 15
        req.httpBody = try JSONSerialization.data(withJSONObject: ["method": method, "params": params])

        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw XrplError.decoding
            }
            return json
        } catch let e as XrplError {
            throw e
        } catch {
            throw XrplError.network(error)
        }
    }
}
