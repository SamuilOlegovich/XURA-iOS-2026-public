import SwiftUI

struct TxDetailSheet: View {
    let tx: XrplTxRecord
    @State private var copiedHash = false

    private var amountText: String {
        guard let drops = tx.amountDrops else { return "—" }
        return String(format: "%.6f XRP", Double(drops) / 1_000_000)
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .long
        f.timeStyle = .medium
        return f
    }()

    var body: some View {
        ZStack {
            Color(red: 0.03, green: 0.03, blue: 0.10).ignoresSafeArea()

            VStack(spacing: 0) {
                // Handle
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

                        // Details card
                        VStack(spacing: 0) {
                            detailRow("From", value: tx.account)
                            if let dest = tx.destination {
                                Divider().background(Color.xuraGlassBorder)
                                detailRow("To", value: dest)
                            }
                            Divider().background(Color.xuraGlassBorder)
                            detailRow("Date", value: Self.dateFormatter.string(from: tx.date))

                            if let memo = tx.memoData, !memo.isEmpty {
                                Divider().background(Color.xuraGlassBorder)
                                detailRow("Memo", value: memo, color: .xuraCyan)
                            }
                        }
                        .xuraGlassCard()
                        .padding(.horizontal, 24)

                        // Hash row with copy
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
                                Button {
                                    UIPasteboard.general.string = tx.hash
                                    withAnimation { copiedHash = true }
                                    Task {
                                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                                        withAnimation { copiedHash = false }
                                    }
                                } label: {
                                    Image(systemName: copiedHash ? "checkmark.circle.fill" : "doc.on.doc")
                                        .foregroundColor(copiedHash ? .xuraSuccess : .xuraTextTertiary)
                                        .font(.title3)
                                }
                                .buttonStyle(.plain)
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

    @ViewBuilder
    private func detailRow(_ label: String, value: String, color: Color = .xuraTextPrimary) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.montserrat(10, weight: .bold))
                .tracking(1.2)
                .foregroundColor(.xuraTextTertiary)
            Text(value)
                .font(.system(size: 13, design: label == "From" || label == "To" ? .monospaced : .default))
                .foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
