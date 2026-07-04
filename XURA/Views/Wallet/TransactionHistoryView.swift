import SwiftUI

// MARK: - Transaction Kind

enum TxKind {
    case gameBet, gameWin, gameLose
    case referralCode, referralReward, lotto
    case regularSend, regularReceive
    case other(String)

    static func classify(_ tx: XrplTxRecord) -> TxKind {
        guard tx.txType == "Payment" else { return .other(tx.txType) }
        guard let memo = tx.memoData?.uppercased() else {
            return tx.isIncoming ? .regularReceive : .regularSend
        }
        if memo.hasPrefix("RLT:REF:CODE:")    { return .referralCode }
        if memo.hasPrefix("RLT:REF:REWARD:")  { return .referralReward }
        if memo.hasPrefix("RLT:LOTTO:")       { return .lotto }
        if tx.isIncoming {
            if memo.contains(":WIN")                                        { return .gameWin }
            if memo.contains(":LOSE")                                       { return .gameLose }
            if memo.hasPrefix("WIN:") || memo.hasPrefix("JKPT:") || memo.hasPrefix("LOTO:") { return .gameWin }
            if memo.hasPrefix("LOSE:")                                      { return .gameLose }
        }
        if !tx.isIncoming && memo.hasPrefix("RLT:") && memo.contains("@") { return .gameBet }
        return tx.isIncoming ? .regularReceive : .regularSend
    }

    var iconName: String {
        switch self {
        case .gameBet:         return "gamecontroller.fill"
        case .gameWin:         return "star.circle.fill"
        case .gameLose:        return "xmark.circle.fill"
        case .referralCode:    return "person.crop.circle.badge.checkmark"
        case .referralReward:  return "gift.fill"
        case .lotto:           return "ticket.fill"
        case .regularSend:     return "arrow.up.right.circle.fill"
        case .regularReceive:  return "arrow.down.left.circle.fill"
        case .other:           return "arrow.2.circlepath"
        }
    }

    var iconColor: Color {
        switch self {
        case .gameWin, .gameBet, .referralReward, .lotto: return .xuraGold
        case .gameLose:        return .xuraPink
        case .referralCode:    return .xuraPurple
        case .regularSend:     return .xuraPink
        case .regularReceive:  return .xuraSuccess
        case .other:           return .xuraGold
        }
    }

    var label: String {
        switch self {
        case .gameBet:         return "Game Bet"
        case .gameWin:         return "WIN"
        case .gameLose:        return "LOST"
        case .referralCode:    return "Referral Code"
        case .referralReward:  return "Referral Reward"
        case .lotto:           return "Lotto Draw"
        case .regularSend:     return "Sent"
        case .regularReceive:  return "Received"
        case .other(let t):    return t
        }
    }

    var labelColor: Color {
        switch self {
        case .gameWin:  return .xuraGold
        case .gameLose: return .xuraPink
        case .gameBet:  return .xuraGold
        default:        return .xuraTextPrimary
        }
    }

    var badgeText: String? {
        switch self {
        case .gameWin:  return "WIN"
        case .gameLose: return "LOSE"
        case .gameBet:  return "BET"
        default:        return nil
        }
    }

    var glowRadius: CGFloat {
        switch self {
        case .gameWin, .gameLose: return 14
        case .gameBet:            return 10
        default:                  return 5
        }
    }

    var glowOpacity: Double {
        switch self {
        case .gameWin, .gameLose: return 0.55
        case .gameBet:            return 0.38
        default:                  return 0.18
        }
    }

    var rowBackground: Color {
        switch self {
        case .gameWin:  return Color.xuraGold.opacity(0.05)
        case .gameLose: return Color.xuraPink.opacity(0.04)
        default:        return Color.xuraBlack
        }
    }

    var accentBarColor: Color? {
        switch self {
        case .gameWin:  return .xuraGold
        case .gameLose: return .xuraPink
        case .gameBet:  return Color.xuraGold.opacity(0.55)
        default:        return nil
        }
    }

    func amountColor(isIncoming: Bool) -> Color {
        switch self {
        case .gameWin:  return .xuraGold
        case .gameLose: return .xuraPink
        case .gameBet:  return .xuraPink
        default:        return isIncoming ? .xuraSuccess : .xuraPink
        }
    }

    func detailLine(memo: String?) -> String? {
        guard let memo else { return nil }
        switch self {
        case .gameBet:
            return parseBetDetail(memo)
        case .gameWin, .gameLose:
            let upper = memo.uppercased()
            let parts = memo.components(separatedBy: ":")
            if upper.contains(":WIN") || upper.contains(":LOSE") {
                let result = parts.count >= 3 ? parts[2] : (parts.count >= 2 ? parts[1] : "")
                return result.isEmpty ? nil : "Result: \(result)"
            }
            if upper.hasPrefix("WIN:") || upper.hasPrefix("LOSE:") || upper.hasPrefix("JKPT:") {
                return parts.count >= 2 ? "Result: \(parts[1])" : nil
            }
            return String(memo.prefix(50))
        case .referralCode:
            let code = memo.components(separatedBy: ":").last ?? ""
            return code.isEmpty ? nil : "Code: \(code)"
        case .referralReward:
            if let amt = memo.components(separatedBy: ":").last { return "Reward: \(amt) XRP" }
            return nil
        default:
            return nil
        }
    }

    private func parseBetDetail(_ memo: String) -> String? {
        let upper = memo.uppercased()
        guard upper.hasPrefix("RLT:") else { return nil }
        let parts = memo.components(separatedBy: ":")
        guard parts.count >= 2 else { return nil }
        let betsPart = parts[1]
        let ref = parts.count >= 3 ? parts[2] : "0"

        var segments: [String] = []
        for item in betsPart.split(separator: ",").map(String.init) {
            let bp = item.split(separator: "@").map(String.init)
            guard let code = bp.first, let amt = bp.last else { continue }
            let c = code.lowercased()
            let name: String
            if      c == "r"              { name = "Red" }
            else if c == "b"              { name = "Black" }
            else if c.hasPrefix("n")      { name = "№\(code.dropFirst())" }
            else                          { name = code.uppercased() }
            segments.append("\(name) \(amt) XRP")
        }
        var line = segments.joined(separator: "  ·  ")
        if ref != "0" { line += "  ·  ref #\(ref)" }
        return line.isEmpty ? nil : line
    }
}

// MARK: - History View

struct TransactionHistoryView: View {
    @Environment(AppCoordinator.self) private var coordinator

    @State private var records:    [XrplTxRecord] = []
    @State private var isLoading  = false
    @State private var errorMsg:  String?
    @State private var selectedTx: XrplTxRecord? = nil

    private var address: String { UserPrefs.walletAddress ?? "" }

    var body: some View {
        ZStack {
            Color.xuraBlack.ignoresSafeArea()

            Group {
                if records.isEmpty {
                    GeometryReader { geo in
                        ScrollView {
                            Group {
                                if isLoading {
                                    ProgressView().tint(.xuraCyan)
                                        .frame(maxWidth: .infinity)
                                        .padding(.top, 120)
                                } else {
                                    emptyState
                                }
                            }
                            .frame(minHeight: geo.size.height)
                        }
                        .refreshable { await load() }
                    }
                } else {
                    List(records) { tx in
                        TxRowView(tx: tx)
                            .listRowBackground(TxKind.classify(tx).rowBackground)
                            .listRowSeparatorTint(Color.xuraGlassBorder)
                            .contentShape(Rectangle())
                            .onTapGesture { selectedTx = tx }
                    }
                    .listStyle(.plain)
                    .refreshable { await load() }
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { coordinator.pop() } label: {
                    Image(systemName: "chevron.left").foregroundColor(.xuraCyan)
                }
            }
            ToolbarItem(placement: .principal) {
                Text("HISTORY").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                if isLoading {
                    ProgressView().tint(.xuraCyan).scaleEffect(0.8)
                }
            }
        }
        .task { await load() }
        .sheet(item: $selectedTx) { tx in
            TxDetailSheet(tx: tx)
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.system(size: 52))
                .foregroundColor(.xuraTextTertiary)

            Text(errorMsg == nil ? "No transactions yet" : "Failed to load")
                .font(.xuraBody)
                .foregroundColor(.xuraTextTertiary)

            if let err = errorMsg {
                Text(err)
                    .font(.xuraMicro)
                    .foregroundColor(.xuraError)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button { Task { await load() } } label: {
                    Text("Retry")
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraCyan)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .xuraActionCard(border: .xuraCyan)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func load() async {
        guard !address.isEmpty else { return }
        isLoading = true
        errorMsg  = nil
        do {
            records = try await XrplClient.fetchTransactions(address: address, limit: 30)
        } catch XrplError.accountNotFound {
            errorMsg = "Account not yet activated.\nSend at least 10 XRP to this address first."
        } catch {
            errorMsg = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - Row

struct TxRowView: View {
    let tx: XrplTxRecord

    private var kind: TxKind { TxKind.classify(tx) }
    private var isSuccess: Bool { tx.result == "tesSUCCESS" }

    private var amountText: String {
        guard let drops = tx.amountDrops, drops > 0 else { return "" }
        let xrp = Double(drops) / 1_000_000
        let sign = tx.isIncoming ? "+" : "−"
        if xrp.truncatingRemainder(dividingBy: 1) == 0 { return "\(sign)\(Int(xrp)) XRP" }
        return String(format: "\(sign)%.2f XRP", xrp)
    }

    private var counterparty: String {
        let raw = tx.isIncoming ? tx.account : (tx.destination ?? tx.account)
        guard raw.count > 14 else { return raw }
        return "\(raw.prefix(6))…\(raw.suffix(6))"
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .short; f.timeStyle = .short; return f
    }()

    var body: some View {
        HStack(spacing: 12) {
            iconView

            VStack(alignment: .leading, spacing: 5) {
                // Label row
                HStack(alignment: .center, spacing: 0) {
                    Text(kind.label)
                        .font(.xuraCardTitle)
                        .foregroundColor(kind.labelColor)

                    if let badge = kind.badgeText {
                        Text(badge)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .tracking(0.7)
                            .foregroundColor(kind.iconColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(kind.iconColor.opacity(0.16))
                            .clipShape(Capsule())
                            .padding(.leading, 7)
                    }

                    Spacer()

                    if !amountText.isEmpty {
                        Text(amountText)
                            .font(.xuraCardTitle)
                            .foregroundColor(kind.amountColor(isIncoming: tx.isIncoming))
                    }
                }

                // Counterparty + date
                HStack {
                    Text(counterparty)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                    Spacer()
                    Text(Self.dateFmt.string(from: tx.date))
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                }

                // Game / referral detail
                if let detail = kind.detailLine(memo: tx.memoData) {
                    Text(detail)
                        .font(.xuraMicro)
                        .foregroundColor(kind.iconColor.opacity(0.80))
                        .lineLimit(1)
                }

                if !isSuccess {
                    Text(tx.result)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                }
            }
        }
        .padding(.vertical, 10)
        .padding(.leading, kind.accentBarColor != nil ? 8 : 0)
        .overlay(alignment: .leading) {
            if let accent = kind.accentBarColor {
                RoundedRectangle(cornerRadius: 2)
                    .fill(accent)
                    .frame(width: 3)
                    .padding(.vertical, 6)
            }
        }
        .opacity(isSuccess ? 1 : 0.5)
    }

    private var iconView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(kind.iconColor.opacity(0.13))
                .frame(width: 48, height: 48)
            RoundedRectangle(cornerRadius: 12)
                .stroke(kind.iconColor.opacity(0.28), lineWidth: 1)
                .frame(width: 48, height: 48)
            Image(systemName: kind.iconName)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(kind.iconColor)
        }
        .shadow(color: kind.iconColor.opacity(kind.glowOpacity), radius: kind.glowRadius, x: 0, y: 0)
    }
}

#Preview {
    NavigationStack {
        TransactionHistoryView()
            .environment(AppCoordinator())
    }
}
