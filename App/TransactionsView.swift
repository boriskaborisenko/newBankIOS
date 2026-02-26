import SwiftUI

struct TransactionsView: View {
    var body: some View {
        TransactionsListScreen(scope: .allCards)
    }
}

enum TransactionsScope {
    case allCards
    case card(UUID)

    var title: String {
        "Transactions"
    }

    var prefersLargeTitle: Bool {
        if case .allCards = self { return true }
        return false
    }

}

enum TransactionsFilter: String, CaseIterable, Identifiable {
    case all
    case income
    case expense

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "All"
        case .income: return "Income"
        case .expense: return "Expense"
        }
    }
}

struct TransactionsListScreen: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    let scope: TransactionsScope

    @State private var selectedFilter: TransactionsFilter = .all

    private var baseItems: [TransactionFeedItem] {
        switch scope {
        case .allCards:
            return TransactionsMockTimeline.items(for: appDataStore.cards)
        case .card(let cardID):
            guard let card = appDataStore.cards.first(where: { $0.id == cardID }) else { return [] }
            return TransactionsMockTimeline.items(for: [card])
        }
    }

    private var contextLabel: String? {
        switch scope {
        case .allCards:
            return nil
        case .card(let cardID):
            guard let card = appDataStore.cards.first(where: { $0.id == cardID }) else { return nil }
            return "\(card.nickname)  •••• \(card.last4)"
        }
    }

    private var filteredItems: [TransactionFeedItem] {
        switch selectedFilter {
        case .all:
            return baseItems
        case .income:
            return baseItems.filter(\.transaction.isIncome)
        case .expense:
            return baseItems.filter { !$0.transaction.isIncome }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Transaction Filter", selection: $selectedFilter) {
                    ForEach(TransactionsFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                if let contextLabel {
                    Text(contextLabel)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 2)
                }

                if filteredItems.isEmpty {
                    ContentUnavailableView(
                        "No Transactions",
                        systemImage: "tray",
                        description: Text("Try a different filter.")
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredItems) { item in
                            NavigationLink {
                                TransactionDetailView(item: item)
                            } label: {
                                TransactionsFeedRow(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(scope.title)
        .navigationBarTitleDisplayMode(scope.prefersLargeTitle ? .large : .inline)
    }
}

struct TransactionFeedItem: Identifiable {
    let card: BankCardMock
    let transaction: CardTransaction
    let date: Date

    var id: String {
        "\(card.id.uuidString)-\(transaction.id.uuidString)"
    }

    var formattedAmount: String {
        CurrencyAmountFormatter.formatSigned(
            amount: transaction.amount,
            isIncome: transaction.isIncome,
            currency: card.currency
        )
    }
}

struct TransactionsFeedRow: View {
    let item: TransactionFeedItem
    var compact: Bool = false

    var body: some View {
        let rowSpacing: CGFloat = compact ? 10 : 12
        let iconSize: CGFloat = compact ? 40 : 44
        let iconCornerRadius: CGFloat = compact ? 10 : 12
        let iconFontSize: CGFloat = compact ? 15 : 16
        let textSpacing: CGFloat = compact ? 2 : 4
        let horizontalPadding: CGFloat = compact ? 10 : 12
        let verticalPadding: CGFloat = compact ? 7 : 10
        let cornerRadius: CGFloat = compact ? 14 : 16

        HStack(spacing: rowSpacing) {
            ZStack {
                RoundedRectangle(cornerRadius: iconCornerRadius, style: .continuous)
                    .fill(item.transaction.iconColor.opacity(0.15))

                Image(systemName: item.transaction.icon)
                    .font(.system(size: iconFontSize, weight: .semibold))
                    .foregroundStyle(item.transaction.iconColor)
            }
            .frame(width: iconSize, height: iconSize)

            VStack(alignment: .leading, spacing: textSpacing) {
                Text(item.transaction.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(item.transaction.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text("•••• \(item.card.last4)  •  \(TransactionsDateFormatter.display.string(from: item.date))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(item.formattedAmount)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(item.transaction.amountColor)
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

struct TransactionDetailView: View {
    let item: TransactionFeedItem

    private var statusText: String { "Completed" }

    private var directionText: String {
        item.transaction.isIncome ? "Income" : "Expense"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(item.transaction.iconColor.opacity(0.14))

                        Image(systemName: item.transaction.icon)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(item.transaction.iconColor)
                    }
                    .frame(width: 64, height: 64)

                    Text(item.transaction.title)
                        .font(.title3.weight(.semibold))
                        .multilineTextAlignment(.center)

                    Text(item.transaction.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Text(item.formattedAmount)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(item.transaction.amountColor)

                    Text(statusText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.green.opacity(0.12))
                        )
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)

                VStack(spacing: 10) {
                    TransactionDetailInfoRow(title: "Card", value: "\(item.card.nickname) •••• \(item.card.last4)")
                    TransactionDetailInfoRow(title: "Date", value: TransactionsDateFormatter.detailDateTime.string(from: item.date))
                    TransactionDetailInfoRow(title: "Type", value: directionText)
                    TransactionDetailInfoRow(title: "Network", value: item.card.brand)
                    TransactionDetailInfoRow(title: "Reference", value: item.transaction.id.uuidString.prefix(8).uppercased())
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Card Used")
                        .font(.headline.weight(.semibold))

                    BankCardMockView(card: item.card)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Transaction")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct TransactionDetailInfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: 12)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

enum TransactionsMockTimeline {
    static func items(for card: BankCardMock) -> [TransactionFeedItem] {
        items(for: [card])
    }

    static func items(for cards: [BankCardMock]) -> [TransactionFeedItem] {
        let flattened = cards.flatMap { card in
            card.recentTransactions.map { transaction -> TransactionFeedItem in
                TransactionFeedItem(card: card, transaction: transaction, date: transaction.date)
            }
        }

        return flattened.sorted { $0.date > $1.date }
    }
}

enum TransactionsDateFormatter {
    static let display: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    static let detailDateTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
