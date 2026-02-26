import SwiftUI
import UIKit

@MainActor
final class AppDataStore: ObservableObject {
    private static let legacyWhiteTestCardID = UUID(uuidString: "EAF10A15-64A8-4A57-B7A1-5B5240F0A001") ?? UUID()

    private enum StorageKeys {
        static let snapshot = "app.dataStore.snapshot.v1"
    }

    @Published var profileFirstName: String {
        didSet { persistIfNeeded() }
    }

    @Published var profileLastName: String {
        didSet { persistIfNeeded() }
    }

    @Published var profileAvatarData: Data? {
        didSet { persistIfNeeded() }
    }

    @Published var cards: [BankCardMock] {
        didSet { persistIfNeeded() }
    }

    @Published var notifications: [BankNotification] {
        didSet { persistIfNeeded() }
    }

    private var isRestoring = false

    init() {
        if let snapshot = Self.loadSnapshot() {
            let restoredCards = snapshot.cards.map(\.cardModel)
            let sanitizedCards = Self.removingLegacyWhiteTestCard(from: restoredCards)
            let removedLegacyCards = sanitizedCards.count != restoredCards.count

            isRestoring = true
            profileFirstName = snapshot.profileFirstName
            profileLastName = snapshot.profileLastName
            profileAvatarData = snapshot.profileAvatarData
            cards = sanitizedCards
            notifications = snapshot.notifications.map(\.notificationModel)
            isRestoring = false

            if cards.isEmpty {
                cards = Self.seededCards()
            }
            if notifications.isEmpty {
                notifications = BankNotification.seeded
            }

            if removedLegacyCards {
                persist()
            }
        } else {
            profileFirstName = "Alex"
            profileLastName = "Morgan"
            profileAvatarData = nil
            cards = Self.seededCards()
            notifications = BankNotification.seeded
        }
    }

    var profileFullName: String {
        let combined = "\(profileFirstName) \(profileLastName)"
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return combined.isEmpty ? "Account" : combined
    }

    var profileTwoLineName: String {
        let first = profileFirstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let last = profileLastName.trimmingCharacters(in: .whitespacesAndNewlines)

        if !first.isEmpty, !last.isEmpty {
            return "\(first)\n\(last)"
        }
        if !first.isEmpty { return first }
        if !last.isEmpty { return last }
        return "Account"
    }

    var profileInitials: String {
        let first = profileFirstName.trimmingCharacters(in: .whitespacesAndNewlines).first
        let last = profileLastName.trimmingCharacters(in: .whitespacesAndNewlines).first
        let initials = [first, last]
            .compactMap { $0 }
            .map { String($0).uppercased() }
            .joined()
        return initials.isEmpty ? "A" : initials
    }

    func cardIndex(for id: UUID) -> Int? {
        cards.firstIndex(where: { $0.id == id })
    }

    var hasUnreadNotifications: Bool {
        notifications.contains(where: \.isUnread)
    }

    func markNotificationAsRead(_ id: UUID) {
        guard let index = notifications.firstIndex(where: { $0.id == id }) else { return }
        guard notifications[index].isUnread else { return }
        notifications[index].isUnread = false
    }

    func addNotification(_ notification: BankNotification) {
        notifications.insert(notification, at: 0)
    }

    func removeNotification(_ id: UUID) {
        notifications.removeAll { $0.id == id }
    }

    func removeNotifications(at offsets: IndexSet) {
        notifications.remove(atOffsets: offsets)
    }

    private func persistIfNeeded() {
        guard !isRestoring else { return }
        persist()
    }

    private func persist() {
        let snapshot = Snapshot(
            profileFirstName: profileFirstName,
            profileLastName: profileLastName,
            profileAvatarData: profileAvatarData,
            cards: cards.map(Snapshot.CardPayload.init),
            notifications: notifications.map(Snapshot.NotificationPayload.init)
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970

        guard let data = try? encoder.encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: StorageKeys.snapshot)
    }

    private static func loadSnapshot() -> Snapshot? {
        guard let data = UserDefaults.standard.data(forKey: StorageKeys.snapshot) else { return nil }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970

        return try? decoder.decode(Snapshot.self, from: data)
    }

    private static func seededCards() -> [BankCardMock] {
        var cards = CardsView.sampleCards
        let referenceDate = makeReferenceDate()
        var runningIndex = 0
        let presetIDs = ["ocean", "emerald", "berry"]

        for cardIndex in cards.indices {
            if cardIndex < presetIDs.count {
                cards[cardIndex].gradientPresetID = presetIDs[cardIndex]
            }

            for transactionIndex in cards[cardIndex].recentTransactions.indices {
                let hoursBack = runningIndex * 5 + cardIndex
                let minutesBack = (runningIndex * 11 + cardIndex * 7) % 60
                let withHours = Calendar.current.date(
                    byAdding: .hour,
                    value: -hoursBack,
                    to: referenceDate
                ) ?? referenceDate
                let date = Calendar.current.date(
                    byAdding: .minute,
                    value: -minutesBack,
                    to: withHours
                ) ?? withHours

                cards[cardIndex].recentTransactions[transactionIndex].date = date
                runningIndex += 1
            }
        }

        return cards
    }

    private static func makeReferenceDate() -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 2
        components.day = 26
        components.hour = 12
        components.minute = 0
        return Calendar.current.date(from: components) ?? Date()
    }

    private static func removingLegacyWhiteTestCard(from cards: [BankCardMock]) -> [BankCardMock] {
        cards.filter { $0.id != legacyWhiteTestCardID }
    }
}

private extension AppDataStore {
    struct Snapshot: Codable {
        let profileFirstName: String
        let profileLastName: String
        let profileAvatarData: Data?
        let cards: [CardPayload]
        let notifications: [NotificationPayload]

        private enum CodingKeys: String, CodingKey {
            case profileFirstName
            case profileLastName
            case profileAvatarData
            case cards
            case notifications
        }

        init(
            profileFirstName: String,
            profileLastName: String,
            profileAvatarData: Data?,
            cards: [CardPayload],
            notifications: [NotificationPayload]
        ) {
            self.profileFirstName = profileFirstName
            self.profileLastName = profileLastName
            self.profileAvatarData = profileAvatarData
            self.cards = cards
            self.notifications = notifications
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            profileFirstName = try container.decodeIfPresent(String.self, forKey: .profileFirstName) ?? "Alex"
            profileLastName = try container.decodeIfPresent(String.self, forKey: .profileLastName) ?? "Morgan"
            profileAvatarData = try container.decodeIfPresent(Data.self, forKey: .profileAvatarData)
            cards = try container.decodeIfPresent([CardPayload].self, forKey: .cards) ?? []
            notifications = try container.decodeIfPresent([NotificationPayload].self, forKey: .notifications) ?? []
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(profileFirstName, forKey: .profileFirstName)
            try container.encode(profileLastName, forKey: .profileLastName)
            try container.encode(profileAvatarData, forKey: .profileAvatarData)
            try container.encode(cards, forKey: .cards)
            try container.encode(notifications, forKey: .notifications)
        }

        struct CardPayload: Codable {
            let id: UUID
            let nickname: String
            let holderName: String
            let last4: String
            let fullNumber: String
            let expiry: String
            let cvc: String
            let brand: String
            let bankID: String?
            let currencyCode: String
            let balance: Decimal
            let startColor: RGBAColor
            let endColor: RGBAColor
            let bankLogoData: Data?
            let customArtworkData: Data?
            let prefersDarkTextOnCustomArtwork: Bool
            let gradientPresetID: String?
            let recentTransactions: [TransactionPayload]

            private enum CodingKeys: String, CodingKey {
                case id
                case nickname
                case holderName
                case last4
                case fullNumber
                case expiry
                case cvc
                case brand
                case bankID
                case currencyCode
                case balance
                case balanceText
                case startColor
                case endColor
                case bankLogoData
                case customArtworkData
                case prefersDarkTextOnCustomArtwork
                case gradientPresetID
                case recentTransactions
            }

            init(_ card: BankCardMock) {
                id = card.id
                nickname = card.nickname
                holderName = card.holderName
                last4 = card.last4
                fullNumber = card.fullNumber
                expiry = card.expiry
                cvc = card.cvc
                brand = card.brand
                bankID = card.bankID
                currencyCode = card.currency.rawValue
                balance = card.balance
                startColor = RGBAColor(card.startColor)
                endColor = RGBAColor(card.endColor)
                bankLogoData = card.bankLogoData
                customArtworkData = card.customArtworkData
                prefersDarkTextOnCustomArtwork = card.prefersDarkTextOnCustomArtwork
                gradientPresetID = card.gradientPresetID
                recentTransactions = card.recentTransactions.map(TransactionPayload.init)
            }

            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                id = try container.decode(UUID.self, forKey: .id)
                nickname = try container.decode(String.self, forKey: .nickname)
                holderName = try container.decode(String.self, forKey: .holderName)
                last4 = try container.decode(String.self, forKey: .last4)
                fullNumber = try container.decode(String.self, forKey: .fullNumber)
                expiry = try container.decode(String.self, forKey: .expiry)
                cvc = try container.decode(String.self, forKey: .cvc)
                brand = try container.decode(String.self, forKey: .brand)
                bankID = try container.decodeIfPresent(String.self, forKey: .bankID)
                startColor = try container.decode(RGBAColor.self, forKey: .startColor)
                endColor = try container.decode(RGBAColor.self, forKey: .endColor)
                customArtworkData = try container.decodeIfPresent(Data.self, forKey: .customArtworkData)
                prefersDarkTextOnCustomArtwork = try container.decodeIfPresent(Bool.self, forKey: .prefersDarkTextOnCustomArtwork) ?? false
                gradientPresetID = try container.decodeIfPresent(String.self, forKey: .gradientPresetID)
                recentTransactions = try container.decodeIfPresent([TransactionPayload].self, forKey: .recentTransactions) ?? []

                let decodedCode = try container.decodeIfPresent(String.self, forKey: .currencyCode) ?? CardCurrency.usd.rawValue
                currencyCode = CardCurrency(rawValue: decodedCode)?.rawValue ?? CardCurrency.usd.rawValue
                bankLogoData = try container.decodeIfPresent(Data.self, forKey: .bankLogoData)

                if let decodedBalance = try container.decodeIfPresent(Decimal.self, forKey: .balance) {
                    balance = decodedBalance
                } else if let legacyBalance = try container.decodeIfPresent(String.self, forKey: .balanceText),
                          let parsedLegacyBalance = LegacyMoneyParser.parseBalance(legacyBalance) {
                    balance = parsedLegacyBalance
                } else {
                    balance = 0
                }
            }

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(id, forKey: .id)
                try container.encode(nickname, forKey: .nickname)
                try container.encode(holderName, forKey: .holderName)
                try container.encode(last4, forKey: .last4)
                try container.encode(fullNumber, forKey: .fullNumber)
                try container.encode(expiry, forKey: .expiry)
                try container.encode(cvc, forKey: .cvc)
                try container.encode(brand, forKey: .brand)
                try container.encode(bankID, forKey: .bankID)
                try container.encode(currencyCode, forKey: .currencyCode)
                try container.encode(balance, forKey: .balance)
                try container.encode(startColor, forKey: .startColor)
                try container.encode(endColor, forKey: .endColor)
                try container.encode(bankLogoData, forKey: .bankLogoData)
                try container.encode(customArtworkData, forKey: .customArtworkData)
                try container.encode(prefersDarkTextOnCustomArtwork, forKey: .prefersDarkTextOnCustomArtwork)
                try container.encode(gradientPresetID, forKey: .gradientPresetID)
                try container.encode(recentTransactions, forKey: .recentTransactions)
            }

            var cardModel: BankCardMock {
                BankCardMock(
                    id: id,
                    nickname: nickname,
                    holderName: holderName,
                    last4: last4,
                    fullNumber: fullNumber,
                    expiry: expiry,
                    cvc: cvc,
                    brand: brand,
                    bankID: bankID,
                    currency: CardCurrency(rawValue: currencyCode) ?? .usd,
                    balance: balance,
                    startColor: startColor.color,
                    endColor: endColor.color,
                    bankLogoData: bankLogoData,
                    customArtworkData: customArtworkData,
                    prefersDarkTextOnCustomArtwork: prefersDarkTextOnCustomArtwork,
                    gradientPresetID: gradientPresetID,
                    recentTransactions: recentTransactions.map(\.transactionModel)
                )
            }
        }

        struct NotificationPayload: Codable {
            let id: UUID
            let category: String
            let title: String
            let message: String
            let date: Date
            let isUnread: Bool
            let symbol: String
            let accentColor: RGBAColor
            let heroStart: RGBAColor
            let heroEnd: RGBAColor
            let imageBadgeText: String

            init(_ notification: BankNotification) {
                id = notification.id
                category = notification.category
                title = notification.title
                message = notification.message
                date = notification.date
                isUnread = notification.isUnread
                symbol = notification.symbol
                accentColor = RGBAColor(notification.accentColor)
                heroStart = RGBAColor(notification.heroStart)
                heroEnd = RGBAColor(notification.heroEnd)
                imageBadgeText = notification.imageBadgeText
            }

            var notificationModel: BankNotification {
                BankNotification(
                    id: id,
                    category: category,
                    title: title,
                    message: message,
                    date: date,
                    isUnread: isUnread,
                    symbol: symbol,
                    accentColor: accentColor.color,
                    heroStart: heroStart.color,
                    heroEnd: heroEnd.color,
                    imageBadgeText: imageBadgeText
                )
            }
        }

        struct TransactionPayload: Codable {
            let id: UUID
            let title: String
            let subtitle: String
            let amount: Decimal
            let isIncome: Bool
            let icon: String
            let iconColorToken: TransactionIconColorToken
            let date: Date

            private enum CodingKeys: String, CodingKey {
                case id
                case title
                case subtitle
                case amount
                case isIncome
                case amountText
                case icon
                case iconColorToken
                case date
            }

            init(_ transaction: CardTransaction) {
                id = transaction.id
                title = transaction.title
                subtitle = transaction.subtitle
                amount = transaction.amount
                isIncome = transaction.isIncome
                icon = transaction.icon
                iconColorToken = TransactionIconColorToken.closest(to: transaction.iconColor)
                date = transaction.date
            }

            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                id = try container.decode(UUID.self, forKey: .id)
                title = try container.decode(String.self, forKey: .title)
                subtitle = try container.decode(String.self, forKey: .subtitle)
                icon = try container.decode(String.self, forKey: .icon)
                iconColorToken = try container.decode(TransactionIconColorToken.self, forKey: .iconColorToken)
                date = try container.decode(Date.self, forKey: .date)

                if let decodedAmount = try container.decodeIfPresent(Decimal.self, forKey: .amount),
                   let decodedIncome = try container.decodeIfPresent(Bool.self, forKey: .isIncome) {
                    amount = decodedAmount
                    isIncome = decodedIncome
                } else if let legacyAmount = try container.decodeIfPresent(String.self, forKey: .amountText),
                          let parsedSigned = LegacyMoneyParser.parseSigned(legacyAmount) {
                    amount = parsedSigned < 0 ? parsedSigned * -1 : parsedSigned
                    isIncome = parsedSigned >= 0
                } else {
                    amount = 0
                    isIncome = false
                }
            }

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(id, forKey: .id)
                try container.encode(title, forKey: .title)
                try container.encode(subtitle, forKey: .subtitle)
                try container.encode(amount, forKey: .amount)
                try container.encode(isIncome, forKey: .isIncome)
                try container.encode(icon, forKey: .icon)
                try container.encode(iconColorToken, forKey: .iconColorToken)
                try container.encode(date, forKey: .date)
            }

            var transactionModel: CardTransaction {
                CardTransaction(
                    id: id,
                    title: title,
                    subtitle: subtitle,
                    amount: amount,
                    isIncome: isIncome,
                    icon: icon,
                    iconColor: iconColorToken.color,
                    date: date
                )
            }
        }
    }

    struct RGBAColor: Codable {
        let red: Double
        let green: Double
        let blue: Double
        let alpha: Double

        init(_ color: Color) {
            let components = Self.components(from: UIColor(color))
            red = components.red
            green = components.green
            blue = components.blue
            alpha = components.alpha
        }

        var color: Color {
            Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
        }

        private static func components(from uiColor: UIColor) -> (red: Double, green: Double, blue: Double, alpha: Double) {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0

            if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
                return (Double(red), Double(green), Double(blue), Double(alpha))
            }

            let cgColor = uiColor.cgColor
            let components = cgColor.components ?? [0, 0, 0, 1]

            switch components.count {
            case 4:
                return (Double(components[0]), Double(components[1]), Double(components[2]), Double(components[3]))
            case 2:
                return (Double(components[0]), Double(components[0]), Double(components[0]), Double(components[1]))
            default:
                return (0, 0, 0, 1)
            }
        }
    }

    enum TransactionIconColorToken: String, Codable, CaseIterable {
        case blue
        case green
        case orange
        case red
        case brown
        case indigo
        case teal
        case gray
        case mint
        case cyan
        case black
        case pink
        case purple

        var color: Color {
            switch self {
            case .blue: return .blue
            case .green: return .green
            case .orange: return .orange
            case .red: return .red
            case .brown: return .brown
            case .indigo: return .indigo
            case .teal: return .teal
            case .gray: return .gray
            case .mint: return .mint
            case .cyan: return .cyan
            case .black: return .black
            case .pink: return .pink
            case .purple: return .purple
            }
        }

        static func closest(to color: Color) -> Self {
            let target = RGBAColor(color)
            return allCases.min { lhs, rhs in
                distance(target, RGBAColor(lhs.color)) < distance(target, RGBAColor(rhs.color))
            } ?? .blue
        }

        private static func distance(_ a: RGBAColor, _ b: RGBAColor) -> Double {
            let dr = a.red - b.red
            let dg = a.green - b.green
            let db = a.blue - b.blue
            let da = a.alpha - b.alpha
            return (dr * dr) + (dg * dg) + (db * db) + (da * da)
        }
    }
}
