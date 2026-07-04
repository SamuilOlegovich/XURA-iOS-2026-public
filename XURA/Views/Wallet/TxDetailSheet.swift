import SwiftUI

struct TxDetailSheet: View {
    let tx: XrplTxRecord

    @State private var copiedHash = false
    @State private var copiedFrom = false
    @State private var copiedTo   = false

    private var amountText: String {
        guard let drops = tx.amountDrops, drops > 0 else { return "—" }
        let xrp = Double(drops) / 1_000_000
        let sign = tx.isIncoming ? "+" : "−"
        if xrp.truncatingRemainder(dividingBy: 1) == 0 { return "\(sign)\(Int(xrp)) XRP" }
        return String(format: "\(sign)%.2f XRP", xrp)
    }

    private static let dateFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .medium
        return f
    }()

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.03, blue: 0.10).ignoresSafeArea()

            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.xuraGlassBorder)
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)
                    .padding(.bottom, 20)

                ScrollView {
                    VStack(spacing: 20) {

                        // Type + icon
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(badgeColor.opacity(0.14))
                                    .frame(width: 52, height: 52)
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(badgeColor.opacity(0.30), lineWidth: 1)
                                    .frame(width: 52, height: 52)
                                Image(systemName: iconName)
                                    .font(.system(size: 22, weight: .medium))
                                    .foregroundColor(badgeColor)
                            }
                            .shadow(color: badgeColor.opacity(kind.glowOpacity), radius: kind.glowRadius, x: 0, y: 0)

                            VStack(alignment: .leading, spacing: 4) {
                                Text(typeLabel)
                                    .font(.montserrat(18, weight: .bold))
                                    .foregroundColor(.xuraTextPrimary)
                                Text(tx.result == "tesSUCCESS" ? "Confirmed" : tx.result)
                                    .font(.xuraMicro)
                                    .foregroundColor(tx.result == "tesSUCCESS" ? .xuraSuccess : .xuraError)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 24)

                        // Amount
                        Text(tx.txType == "Payment" ? amountText : tx.txType)
                            .font(.montserrat(32, weight: .bold))
                            .foregroundColor(amountColor)
                            .padding(.horizontal, 24)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        // Main details card
                        VStack(spacing: 0) {
                            addressRow("From", value: tx.account, copied: $copiedFrom)
                            if let dest = tx.destination {
                                Divider().background(Color.xuraGlassBorder)
                                addressRow("To", value: dest, copied: $copiedTo)
                            }
                            Divider().background(Color.xuraGlassBorder)
                            detailRow("Date", value: Self.dateFmt.string(from: tx.date))
                        }
                        .xuraGlassCard()
                        .padding(.horizontal, 24)

                        // Game details card
                        gameDetailsSection
                            .padding(.horizontal, 24)

                        // Hash
                        VStack(alignment: .leading, spacing: 8) {
                            Text("TRANSACTION HASH")
                                .font(.montserrat(10, weight: .bold))
                                .tracking(1.5)
                                .foregroundColor(.xuraTextTertiary)
                            HStack(spacing: 8) {
                                Text(tx.hash)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundColor(.xuraTextTertiary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                copyButton(value: tx.hash, copied: $copiedHash)
                            }
                        }
                        .padding(16)
                        .xuraGlassCard()
                        .padding(.horizontal, 24)

                        // Explorer link
                        Link(destination: explorerURL) {
                            HStack {
                                Spacer()
                                Label("View on XRPL Explorer", systemImage: "safari.fill")
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraCyan)
                                Spacer()
                            }
                            .frame(height: 56)
                            .xuraActionCard(border: .xuraCyan)
                            .padding(.horizontal, 24)
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 32)
                    }
                }
            }
        }
    }

    // MARK: - Game details

    @ViewBuilder
    private var gameDetailsSection: some View {
        let k = kind
        switch k {
        case .gameBet:
            if let memo = tx.memoData {
                let bets = parseBets(memo)
                let ref  = parseRef(memo)
                if !bets.isEmpty {
                    gameCard(title: "GAME BET", icon: "gamecontroller.fill", color: .xuraGold) {
                        ForEach(Array(bets.enumerated()), id: \.offset) { i, bet in
                            if i > 0 { Divider().background(Color.xuraGlassBorder) }
                            HStack {
                                Text(bet.name)
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraTextPrimary)
                                Spacer()
                                Text("−\(bet.amount) XRP")
                                    .font(.xuraCardTitle)
                                    .foregroundColor(.xuraPink)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                        if let ref, ref != "0" {
                            Divider().background(Color.xuraGlassBorder)
                            HStack {
                                Text("Referral")
                                    .font(.xuraMicro)
                                    .foregroundColor(.xuraTextTertiary)
                                Spacer()
                                Text("#\(ref)")
                                    .font(.xuraMicro)
                                    .foregroundColor(.xuraTextTertiary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                    }
                }
            }

        case .gameWin:
            if let memo = tx.memoData { gameResultCard(memo: memo, isWin: true) }

        case .gameLose:
            if let memo = tx.memoData { gameResultCard(memo: memo, isWin: false) }

        case .referralReward:
            if let memo = tx.memoData {
                let amt = memo.components(separatedBy: ":").last ?? ""
                gameCard(title: "REFERRAL", icon: "gift.fill", color: .xuraGold) {
                    HStack {
                        Text("Reward")
                            .font(.xuraCardTitle)
                            .foregroundColor(.xuraTextPrimary)
                        Spacer()
                        Text("+\(amt) XRP")
                            .font(.xuraCardTitle)
                            .foregroundColor(.xuraSuccess)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
            }

        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func gameResultCard(memo: String, isWin: Bool) -> some View {
        let color: Color = isWin ? .xuraCyan : .xuraPurple
        let icon = isWin ? "star.circle.fill" : "xmark.circle.fill"
        let resultStr = parseGameResult(memo)
        gameCard(title: "GAME RESULT", icon: icon, color: color) {
            HStack {
                Text("Outcome").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                Spacer()
                Text(isWin ? "WIN" : "LOST")
                    .font(.montserrat(14, weight: .bold))
                    .foregroundColor(color)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            if let r = resultStr {
                Divider().background(Color.xuraGlassBorder)
                HStack {
                    Text("Result").font(.xuraCardTitle).foregroundColor(.xuraTextPrimary)
                    Spacer()
                    Text(r).font(.xuraCardTitle).foregroundColor(.xuraTextTertiary)
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
        }
    }

    @ViewBuilder
    private func gameCard<Content: View>(title: String, icon: String, color: Color, @ViewBuilder rows: () -> Content) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(color)
                Text(title)
                    .font(.montserrat(10, weight: .bold))
                    .tracking(1.5)
                    .foregroundColor(.xuraTextTertiary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider().background(Color.xuraGlassBorder)
            rows()
        }
        .xuraGlassCard()
    }

    // MARK: - Row builders

    @ViewBuilder
    private func addressRow(_ label: String, value: String, copied: Binding<Bool>) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.montserrat(10, weight: .bold))
                    .tracking(1.2)
                    .foregroundColor(.xuraTextTertiary)
                Text(value)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(.xuraTextPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            copyButton(value: value, copied: copied)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func detailRow(_ label: String, value: String, color: Color = .xuraTextPrimary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.montserrat(10, weight: .bold))
                .tracking(1.2)
                .foregroundColor(.xuraTextTertiary)
            Text(value)
                .foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func copyButton(value: String, copied: Binding<Bool>) -> some View {
        Button {
            UIPasteboard.general.string = value
            withAnimation { copied.wrappedValue = true }
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                withAnimation { copied.wrappedValue = false }
            }
        } label: {
            Image(systemName: copied.wrappedValue ? "checkmark.circle.fill" : "doc.on.doc")
                .foregroundColor(copied.wrappedValue ? .xuraSuccess : .xuraTextTertiary)
                .font(.system(size: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Parsers

    private func parseBets(_ memo: String) -> [(name: String, amount: String)] {
        let upper = memo.uppercased()
        guard upper.hasPrefix("RLT:") else { return [] }
        let parts = memo.components(separatedBy: ":")
        guard parts.count >= 2 else { return [] }
        return parts[1].split(separator: ",").compactMap { item in
            let bp = item.split(separator: "@").map(String.init)
            guard let code = bp.first, let amt = bp.last else { return nil }
            let c = code.lowercased()
            let name: String
            if      c == "r"          { name = "Red" }
            else if c == "b"          { name = "Black" }
            else if c.hasPrefix("n")  { name = "Number \(code.dropFirst())" }
            else                      { name = code.uppercased() }
            return (name: name, amount: amt)
        }
    }

    private func parseRef(_ memo: String) -> String? {
        let parts = memo.components(separatedBy: ":")
        return parts.count >= 3 ? parts[2] : nil
    }

    private func parseGameResult(_ memo: String) -> String? {
        let parts = memo.components(separatedBy: ":")
        // RLT:{result}:WIN/LOSE → parts[1]
        if parts.count >= 2 {
            let second = parts[1]
            if !second.isEmpty && second != "WIN" && second != "LOSE" { return second }
        }
        // WIN:number or LOSE:number
        if parts.count >= 2 { return parts[1] }
        return nil
    }

    // MARK: - Helpers

    private var kind: TxKind {
        tx.result == "tesSUCCESS" ? TxKind.classify(tx) : .other(tx.txType)
    }

    private var explorerURL: URL {
        let base = UserPrefs.isMainnet
            ? "https://livenet.xrpl.org/transactions/"
            : "https://testnet.xrpl.org/transactions/"
        return URL(string: base + tx.hash)!
    }

    private var badgeColor: Color {
        if tx.result != "tesSUCCESS" { return .xuraError }
        return kind.iconColor
    }

    private var iconName: String { kind.iconName }
    private var typeLabel: String { kind.label }
    private var amountColor: Color { kind.amountColor(isIncoming: tx.isIncoming) }
}
