import SwiftUI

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
                            .listRowBackground(Color.xuraBlack)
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

    private var isSuccess: Bool  { tx.result == "tesSUCCESS" }
    private var isPayment: Bool  { tx.txType == "Payment" }
    private var incoming: Bool   { tx.isIncoming }

    private var amountText: String {
        guard let drops = tx.amountDrops else { return "—" }
        return String(format: "%.6f XRP", Double(drops) / 1_000_000)
    }

    private var counterparty: String {
        let raw = incoming ? tx.account : (tx.destination ?? tx.account)
        guard raw.count > 14 else { return raw }
        return "\(raw.prefix(6))…\(raw.suffix(6))"
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .short
        f.timeStyle = .short
        return f
    }()

    var body: some View {
        HStack(spacing: 12) {
            // Direction badge
            Circle()
                .fill(badgeColor.opacity(0.15))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: iconName)
                        .foregroundColor(badgeColor)
                        .font(.body.bold())
                )

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(label)
                        .font(.xuraCardTitle)
                        .foregroundColor(.xuraTextPrimary)
                    Spacer()
                    if isPayment {
                        Text(amountText)
                            .font(.xuraCardTitle)
                            .foregroundColor(incoming ? .xuraSuccess : .xuraPink)
                    }
                }

                HStack {
                    Text(counterparty)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                    Spacer()
                    Text(Self.dateFormatter.string(from: tx.date))
                        .font(.xuraMicro)
                        .foregroundColor(.xuraTextTertiary)
                }

                if let memo = tx.memoData, !memo.isEmpty {
                    Text(memo.prefix(60))
                        .font(.xuraMicro)
                        .foregroundColor(.xuraCyan)
                        .lineLimit(1)
                }

                if !isSuccess {
                    Text(tx.result)
                        .font(.xuraMicro)
                        .foregroundColor(.xuraError)
                }
            }
        }
        .padding(.vertical, 8)
        .opacity(isSuccess ? 1 : 0.5)
    }

    private var badgeColor: Color {
        if !isSuccess { return .xuraError }
        if !isPayment { return .xuraGold }
        return incoming ? .xuraSuccess : .xuraPink
    }

    private var iconName: String {
        if !isPayment { return "arrow.2.circlepath" }
        return incoming ? "arrow.down" : "arrow.up"
    }

    private var label: String {
        if !isPayment { return tx.txType }
        return incoming ? "Received" : "Sent"
    }
}

#Preview {
    NavigationStack {
        TransactionHistoryView()
            .environment(AppCoordinator())
    }
}
