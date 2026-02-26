import SwiftUI

struct BankNotification: Identifiable {
    var id: UUID = UUID()
    var category: String
    var title: String
    var message: String
    var date: Date
    var isUnread: Bool
    var symbol: String
    var accentColor: Color
    var heroStart: Color
    var heroEnd: Color
    var imageBadgeText: String
}

extension BankNotification {
    static let seeded: [BankNotification] = [
        .init(
            category: "Card Activity",
            title: "Payment Approved",
            message: "Your card •••• 2741 was charged $74.10 at Whole Foods.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 26, hour: 9, minute: 40),
            isUnread: true,
            symbol: "cart.fill",
            accentColor: .orange,
            heroStart: Color(red: 0.98, green: 0.56, blue: 0.16),
            heroEnd: Color(red: 0.95, green: 0.32, blue: 0.22),
            imageBadgeText: "Groceries"
        ),
        .init(
            category: "Transfer",
            title: "Incoming Transfer",
            message: "You received $500.00 from Main Account to Savings Card.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 26, hour: 8, minute: 15),
            isUnread: true,
            symbol: "arrow.down.left.circle.fill",
            accentColor: .green,
            heroStart: Color(red: 0.10, green: 0.58, blue: 0.38),
            heroEnd: Color(red: 0.16, green: 0.78, blue: 0.58),
            imageBadgeText: "Income"
        ),
        .init(
            category: "Security",
            title: "New Device Sign-In",
            message: "A new sign-in to your account was detected from San Francisco, CA.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 25, hour: 21, minute: 5),
            isUnread: false,
            symbol: "lock.shield.fill",
            accentColor: Color.brandAccent,
            heroStart: Color(red: 0.86, green: 0.20, blue: 0.28),
            heroEnd: Color(red: 0.98, green: 0.43, blue: 0.46),
            imageBadgeText: "Secure"
        ),
        .init(
            category: "Wallet",
            title: "Card Added to Wallet",
            message: "Travel Credit •••• 8824 was added to Apple Wallet successfully.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 25, hour: 13, minute: 20),
            isUnread: false,
            symbol: "wallet.pass.fill",
            accentColor: .indigo,
            heroStart: Color(red: 0.31, green: 0.31, blue: 0.80),
            heroEnd: Color(red: 0.55, green: 0.45, blue: 0.95),
            imageBadgeText: "Wallet"
        ),
        .init(
            category: "Rewards",
            title: "Cashback Posted",
            message: "$12.45 cashback was added to your Main Debit card rewards balance.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 24, hour: 18, minute: 32),
            isUnread: false,
            symbol: "sparkles",
            accentColor: .pink,
            heroStart: Color(red: 0.90, green: 0.34, blue: 0.62),
            heroEnd: Color(red: 0.98, green: 0.58, blue: 0.64),
            imageBadgeText: "Rewards"
        ),
        .init(
            category: "Reminder",
            title: "Statement Ready",
            message: "Your February statement is ready for review and download.",
            date: NotificationSeedDate.make(year: 2026, month: 2, day: 24, hour: 9, minute: 10),
            isUnread: false,
            symbol: "doc.text.fill",
            accentColor: .teal,
            heroStart: Color(red: 0.12, green: 0.57, blue: 0.62),
            heroEnd: Color(red: 0.22, green: 0.79, blue: 0.78),
            imageBadgeText: "Statement"
        )
    ]
}

private enum NotificationSeedDate {
    static func make(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? Date()
    }
}
