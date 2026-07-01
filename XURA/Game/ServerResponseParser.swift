import Foundation

enum GameResult {
    case win(text: String, number: String)
    case lose(text: String, number: String)
    case lotto(date: String)
    case referralCode(String)
    case referralReward(String)
    case unknown
}

struct ServerResponseParser {
    static func parse(hexMemo: String) -> GameResult {
        guard let data = Data(hexString: hexMemo),
              let text = String(data: data, encoding: .utf8)?.uppercased()
        else { return .unknown }

        if text.hasPrefix("RLT:") {
            let parts = text.components(separatedBy: ":")
            switch parts[safe: 1] {
            case "LOTTO":
                return .lotto(date: parts[safe: 3] ?? "")
            case "REF":
                if parts[safe: 2] == "CODE"   { return .referralCode(parts[safe: 3] ?? "") }
                if parts[safe: 2] == "REWARD" { return .referralReward(parts[safe: 3] ?? "") }
            default:
                let number  = parts[safe: 1] ?? ""
                let outcome = parts[safe: 2] ?? ""
                return outcome == "WIN"
                    ? .win(text: text, number: number)
                    : .lose(text: text, number: number)
            }
        } else {
            let parts  = text.split(separator: ":", maxSplits: 1).map(String.init)
            let cmd    = parts[safe: 0] ?? ""
            let number = parts[safe: 1] ?? ""
            switch cmd {
            case "WIN", "JKPT", "LOTO": return .win(text: text, number: number)
            case "LOSE":                 return .lose(text: text, number: number)
            default:                     break
            }
        }
        return .unknown
    }
}

extension Data {
    init?(hexString: String) {
        let hex = hexString.replacingOccurrences(of: " ", with: "")
        guard hex.count % 2 == 0 else { return nil }
        var data = Data(capacity: hex.count / 2)
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else { return nil }
            data.append(byte)
            index = next
        }
        self = data
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
