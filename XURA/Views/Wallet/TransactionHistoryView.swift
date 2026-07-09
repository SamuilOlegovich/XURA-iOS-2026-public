import SwiftUI

// MARK: - Transaction Kind

enum TxKind {
    case slotBet, slotWin, slotLose
    case rouletteBet, rouletteWin, rouletteLose
    case referralCode, referralReward, lotto
    case regularSend, regularReceive
    case other(String)

    // MARK: Classify

    static func classify(_ tx: XrplTxRecord) -> TxKind {
        guard tx.txType == "Payment" else { return .other(tx.txType) }
        guard let memo = tx.memoData?.uppercased() else {
            return tx.isIncoming ? .regularReceive : .regularSend
        }

        if memo.hasPrefix("RLT:REF:CODE:")   { return .referralCode }
        if memo.hasPrefix("RLT:REF:REWARD:") { return .referralReward }
        if memo.hasPrefix("RLT:LOTTO:")      { return .lotto }

        if memo.hasPrefix("SLOT:") {
            if tx.isIncoming { return memo.contains(":WIN") ? .slotWin : .slotLose }
            return .slotBet
        }

        if memo.hasPrefix("RLT:") {
            if tx.isIncoming {
                if memo.contains(":WIN")  { return .rouletteWin }
                return .rouletteLose
            }
            return .rouletteBet
        }

        if tx.isIncoming {
            if memo.hasPrefix("WIN:") || memo.hasPrefix("JKPT:") || memo.hasPrefix("LOTO:") {
                return .rouletteWin
            }
            if memo.hasPrefix("LOSE:") { return .rouletteLose }
        }

        return tx.isIncoming ? .regularReceive : .regularSend
    }

    // MARK: Icon

    var iconName: String {
        switch self {
        case .slotBet:        return "rectangle.split.3x1"
        case .slotWin:        return "star.fill"
        case .slotLose:       return "bolt.slash.fill"
        case .rouletteBet:    return "chart.pie.fill"
        case .rouletteWin:    return "star.circle.fill"
        case .rouletteLose:   return "minus.circle.fill"
        case .referralCode:   return "person.badge.key.fill"
        case .referralReward: return "gift.fill"
        case .lotto:          return "dice.fill"
        case .regularSend:    return "paperplane.fill"
        case .regularReceive: return "arrow.down.circle.fill"
        case .other:          return "arrow.2.circlepath"
        }
    }

    var iconFontSize: CGFloat {
        switch self {
        case .slotBet:                       return 21
        case .slotWin:                       return 26
        case .slotLose:                      return 22
        case .rouletteBet:                   return 24
        case .rouletteWin:                   return 26
        case .rouletteLose:                  return 24
        case .referralCode, .referralReward: return 22
        case .lotto:                         return 24
        case .regularSend:                   return 22
        case .regularReceive, .other:        return 24
        }
    }

    // MARK: Color

    var iconColor: Color {
        switch self {
        case .slotBet, .slotWin, .slotLose:             return .xuraPurple
        case .rouletteBet, .rouletteWin, .rouletteLose: return .xuraGold
        case .referralCode:                              return .xuraPurple
        case .referralReward, .lotto:                   return .xuraGold
        case .regularSend:                               return .xuraPink
        case .regularReceive:                            return .xuraSuccess
        case .other:                                     return .xuraGold
        }
    }

    // MARK: Label

    var label: String {
        switch self {
        case .slotBet:        return "Slot Bet"
        case .slotWin:        return "Slot WIN"
        case .slotLose:       return "Slot LOSE"
        case .rouletteBet:    return "Roulette Bet"
        case .rouletteWin:    return "Roulette WIN"
        case .rouletteLose:   return "Roulette LOSE"
        case .referralCode:   return "Referral Code"
        case .referralReward: return "Referral Reward"
        case .lotto:          return "Lotto Draw"
        case .regularSend:    return "Sent"
        case .regularReceive: return "Received"
        case .other(let t):   return t
        }
    }

    var labelColor: Color { .xuraTextPrimary }
    var badgeText: String? { nil }

    // MARK: Glow

    var glowRadius: CGFloat {
        switch self {
        case .slotWin, .rouletteWin:   return 16
        case .slotLose, .rouletteLose: return 8
        case .slotBet, .rouletteBet:   return 10
        default:                        return 5
        }
    }

    var glowOpacity: Double {
        switch self {
        case .slotWin, .rouletteWin:   return 0.60
        case .slotLose, .rouletteLose: return 0.30
        case .slotBet, .rouletteBet:   return 0.40
        default:                        return 0.18
        }
    }

    var rowBackground: Color {
        switch self {
        case .slotWin:     return Color.xuraPurple.opacity(0.06)
        case .rouletteWin: return Color.xuraGold.opacity(0.05)
        default:           return Color.xuraBlack
        }
    }

    func amountColor(isIncoming: Bool) -> Color {
        isIncoming ? .xuraSuccess : .xuraPink
    }

    // MARK: Detail line

    func detailLine(memo: String?) -> String? {
        guard let memo else { return nil }
        let upper = memo.uppercased()
        switch self {
        case .slotBet:
            if let amt = memo.components(separatedBy: ":")[safe: 1] { return "Bet: \(amt) XRP" }
            return nil
        case .slotWin, .slotLose:
            let stops = upper.components(separatedBy: ":")[safe: 1] ?? ""
            return stops.isEmpty ? nil : "Stops: \(stops)"
        case .rouletteBet:
            return parseBetDetail(memo)
        case .rouletteWin, .rouletteLose:
            let info = upper.components(separatedBy: ":")[safe: 1] ?? ""
            if info == "R" { return "Result: Red" }
            if info == "B" { return "Result: Black" }
            if let n = Int(info) { return "Number: \(n)" }
            return info.isEmpty ? nil : "Result: \(info)"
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
            if      c == "r"         { name = "Red" }
            else if c == "b"         { name = "Black" }
            else if c.hasPrefix("n") { name = "№\(code.dropFirst())" }
            else                     { name = code.uppercased() }
            segments.append("\(name) \(amt) XRP")
        }
        var line = segments.joined(separator: "  ·  ")
        if ref != "0" { line += "  ·  ref #\(ref)" }
        return line.isEmpty ? nil : line
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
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
                            .onAppear { HapticManager.tap() }
                            .onTapGesture { HapticManager.tap(); selectedTx = tx }
                    }
                    .listStyle(.plain)
                    .refreshable { await load() }
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button { UiSoundPlayer.shared.play(.tap); coordinator.pop() } label: {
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
        #if DEBUG
        if let mocks = coordinator.debugMockTxRecords {
            records = mocks
            isLoading = false
            if let memo = coordinator.debugAutoSelectTxMemo,
               let match = records.first(where: { $0.memoData == memo }) {
                try? await Task.sleep(nanoseconds: 600_000_000)
                selectedTx = match
            }
            return
        }
        #endif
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

    @State private var pulsing = false

    private var kind: TxKind { TxKind.classify(tx) }
    private var isSuccess: Bool { tx.result == "tesSUCCESS" }

    private var animDelay: Double {
        let sum = tx.hash.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return Double(sum % 19) * 0.1
    }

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

                HStack {
                    Text(counterparty)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                    Spacer()
                    Text(Self.dateFmt.string(from: tx.date))
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                }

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
        .opacity(isSuccess ? 1 : 0.5)
    }

    private var iconView: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 13)
                .fill(kind.iconColor.opacity(pulsing ? 0.20 : 0.10))
                .frame(width: 52, height: 52)
            RoundedRectangle(cornerRadius: 13)
                .stroke(kind.iconColor.opacity(pulsing ? 0.46 : 0.20), lineWidth: 1)
                .frame(width: 52, height: 52)
            Image(systemName: kind.iconName)
                .font(.system(size: kind.iconFontSize, weight: .semibold))
                .foregroundColor(kind.iconColor)
                .scaleEffect(pulsing ? 1.09 : 0.95)
        }
        .shadow(
            color: kind.iconColor.opacity(pulsing ? kind.glowOpacity : kind.glowOpacity * 0.35),
            radius: pulsing ? kind.glowRadius : kind.glowRadius * 0.4,
            x: 0, y: 0
        )
        .onAppear {
            guard UserPrefs.animationsEnabled else { pulsing = true; return }
            DispatchQueue.main.asyncAfter(deadline: .now() + animDelay) {
                withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        TransactionHistoryView()
            .environment(AppCoordinator())
    }
}
