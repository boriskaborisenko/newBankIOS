import SwiftUI
import UIKit

struct CardsView: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    static let sampleCards: [BankCardMock] = [
        .init(
            nickname: "Main Debit",
            holderName: "ALEX MORGAN",
            last4: "2741",
            fullNumber: "4024007159322741",
            expiry: "08/28",
            cvc: "381",
            brand: "VISA",
            bankID: "monobank",
            currency: .usd,
            balance: 4280.34,
            startColor: Color(red: 0.09, green: 0.24, blue: 0.63),
            endColor: Color(red: 0.18, green: 0.56, blue: 0.94),
            recentTransactions: [
                .init(title: "Starbucks", subtitle: "Coffee", amount: 6.80, isIncome: false, icon: "cup.and.saucer.fill", iconColor: .brown),
                .init(title: "Apple", subtitle: "App Store", amount: 12.99, isIncome: false, icon: "apple.logo", iconColor: .black),
                .init(title: "Salary", subtitle: "Acme Inc.", amount: 3200.00, isIncome: true, icon: "arrow.down.circle.fill", iconColor: .green),
                .init(title: "Uber", subtitle: "Transport", amount: 18.45, isIncome: false, icon: "car.fill", iconColor: Color.brandAccent),
                .init(title: "Whole Foods", subtitle: "Groceries", amount: 74.10, isIncome: false, icon: "cart.fill", iconColor: .orange)
            ]
        ),
        .init(
            nickname: "Travel Credit",
            holderName: "ALEX MORGAN",
            last4: "8824",
            fullNumber: "5412759834108824",
            expiry: "11/27",
            cvc: "640",
            brand: "MASTERCARD",
            bankID: "maib",
            currency: .eur,
            balance: 1965.80,
            startColor: Color(red: 0.05, green: 0.32, blue: 0.23),
            endColor: Color(red: 0.13, green: 0.71, blue: 0.53),
            recentTransactions: [
                .init(title: "Booking.com", subtitle: "Hotel", amount: 248.00, isIncome: false, icon: "bed.double.fill", iconColor: .indigo),
                .init(title: "Lufthansa", subtitle: "Flight", amount: 512.60, isIncome: false, icon: "airplane", iconColor: .cyan),
                .init(title: "Airport Lounge", subtitle: "Membership", amount: 35.00, isIncome: false, icon: "chair.lounge.fill", iconColor: .mint),
                .init(title: "Refund", subtitle: "Trip Adjustment", amount: 42.15, isIncome: true, icon: "arrow.uturn.left.circle.fill", iconColor: .green),
                .init(title: "Airbnb", subtitle: "Stay", amount: 178.90, isIncome: false, icon: "house.fill", iconColor: .red)
            ]
        ),
        .init(
            nickname: "Savings Card",
            holderName: "ALEX MORGAN",
            last4: "1049",
            fullNumber: "4386521098771049",
            expiry: "03/29",
            cvc: "114",
            brand: "VISA",
            bankID: "monobank",
            currency: .uah,
            balance: 12540.12,
            startColor: Color(red: 0.31, green: 0.13, blue: 0.45),
            endColor: Color(red: 0.78, green: 0.26, blue: 0.62),
            recentTransactions: [
                .init(title: "Transfer In", subtitle: "From Main Account", amount: 500.00, isIncome: true, icon: "arrow.down.left.circle.fill", iconColor: .green),
                .init(title: "Interest", subtitle: "Monthly payout", amount: 4.72, isIncome: true, icon: "percent", iconColor: .teal),
                .init(title: "Transfer Out", subtitle: "To Brokerage", amount: 200.00, isIncome: false, icon: "arrow.up.right.circle.fill", iconColor: .orange),
                .init(title: "ATM", subtitle: "Cash Deposit", amount: 120.00, isIncome: true, icon: "banknote.fill", iconColor: .green),
                .init(title: "Service Fee", subtitle: "Account", amount: 2.00, isIncome: false, icon: "doc.text.fill", iconColor: .gray)
            ]
        )
    ]
    private var cards: [BankCardMock] {
        appDataStore.cards
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(cards) { card in
                    NavigationLink {
                        CardDetailView(cardID: card.id)
                    } label: {
                        BankCardMockView(card: card)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    // Placeholder action for future flow.
                } label: {
                    Label("Add Card", systemImage: "plus")
                        .font(.headline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandAccent)
                .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Cards")
        .navigationBarTitleDisplayMode(.large)
    }
}

struct BankCardMock: Identifiable {
    var id: UUID = UUID()
    var nickname: String
    var holderName: String
    var last4: String
    var fullNumber: String
    var expiry: String
    var cvc: String
    var brand: String
    var bankID: String? = nil
    var currency: CardCurrency
    var balance: Decimal
    var startColor: Color
    var endColor: Color
    var bankLogoData: Data? = nil
    var customArtworkData: Data? = nil
    var prefersDarkTextOnCustomArtwork: Bool = false
    var gradientPresetID: String? = nil
    var recentTransactions: [CardTransaction]

    var maskedDisplayNumber: String {
        "****  ****  ****  \(last4)"
    }

    var formattedFullNumber: String {
        stride(from: 0, to: fullNumber.count, by: 4).map { startIndex in
            let start = fullNumber.index(fullNumber.startIndex, offsetBy: startIndex)
            let end = fullNumber.index(start, offsetBy: 4, limitedBy: fullNumber.endIndex) ?? fullNumber.endIndex
            return String(fullNumber[start..<end])
        }
        .joined(separator: " ")
    }

    var formattedBalance: String {
        CurrencyAmountFormatter.format(balance, currency: currency)
    }

    var customArtworkImage: UIImage? {
        guard let customArtworkData else { return nil }
        return UIImage(data: customArtworkData)
    }

    var bankLogoImage: UIImage? {
        guard let bankLogoData else { return nil }
        return UIImage(data: bankLogoData)
    }

    var bankIdentity: BankIdentity? {
        BankCatalog.bank(for: bankID)
    }

    var preferredBankLogoAssetName: String? {
        guard let bankIdentity else { return nil }
        return usesDarkCardText ? bankIdentity.blackLogoAssetName : bankIdentity.whiteLogoAssetName
    }

    var usesDarkCardText: Bool {
        if customArtworkData != nil {
            return prefersDarkTextOnCustomArtwork
        }
        return gradientLuminance > 0.74
    }

    var cardPrimaryTextColor: Color {
        usesDarkCardText ? Color.black.opacity(0.9) : .white
    }

    var cardSecondaryTextColor: Color {
        usesDarkCardText ? Color.black.opacity(0.62) : .white.opacity(0.72)
    }

    var cardPanelFillColor: Color {
        usesDarkCardText ? Color.black.opacity(0.07) : .white.opacity(0.12)
    }

    var cardIconButtonFillColor: Color {
        usesDarkCardText ? Color.black.opacity(0.08) : .white.opacity(0.12)
    }

    var cardInteractiveIconColor: Color {
        usesDarkCardText ? Color.black.opacity(0.88) : .white.opacity(0.95)
    }

    private var gradientLuminance: CGFloat {
        (Self.relativeLuminance(of: startColor) + Self.relativeLuminance(of: endColor)) / 2
    }

    private static func relativeLuminance(of color: Color) -> CGFloat {
        let uiColor = UIColor(color)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        if uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            return (0.2126 * red) + (0.7152 * green) + (0.0722 * blue)
        }

        guard let components = uiColor.cgColor.components else { return 0.5 }
        if components.count >= 3 {
            return (0.2126 * components[0]) + (0.7152 * components[1]) + (0.0722 * components[2])
        }
        if let mono = components.first {
            return mono
        }
        return 0.5
    }
}

struct CardTransaction: Identifiable {
    var id: UUID = UUID()
    var title: String
    var subtitle: String
    var amount: Decimal
    var isIncome: Bool
    var icon: String
    var iconColor: Color
    var date: Date = Date()

    var amountColor: Color {
        isIncome ? .green : .primary
    }

    func formattedAmount(currency: CardCurrency) -> String {
        CurrencyAmountFormatter.formatSigned(amount: amount, isIncome: isIncome, currency: currency)
    }
}

struct BankCardMockView: View {
    let card: BankCardMock

    private let cardAspectRatio: CGFloat = 1.586

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack {
                BankCardSurfaceBackground(card: card, cornerRadius: 24)

                VStack(alignment: .leading, spacing: 0) {
                    let logoBandHeight = min(size.height * 0.16, 36)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .top) {
                            CardBankLogoMarkView(
                                card: card,
                                width: min(size.width * 0.34, 120),
                                height: logoBandHeight
                            )
                            .frame(height: logoBandHeight, alignment: .topLeading)

                            Spacer()

                            CardBrandLogoView(card: card, width: min(size.width * 0.16, 58))
                                .frame(height: logoBandHeight, alignment: .topTrailing)
                                .offset(y: 3)
                        }

                        Text(card.nickname)
                            .font(.system(size: min(size.width * 0.06, 22), weight: .semibold))
                            .foregroundStyle(card.cardPrimaryTextColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Spacer()

                    Text(card.maskedDisplayNumber)
                        .font(.system(size: min(size.width * 0.058, 20), weight: .semibold, design: .monospaced))
                        .foregroundStyle(card.cardPrimaryTextColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                        .tracking(0.4)

                    Spacer(minLength: size.height * 0.06)

                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CARD HOLDER")
                                .font(.system(size: min(size.width * 0.028, 10), weight: .medium))
                                .foregroundStyle(card.cardSecondaryTextColor)
                            Text(card.holderName)
                                .font(.system(size: min(size.width * 0.04, 14), weight: .semibold))
                                .foregroundStyle(card.cardPrimaryTextColor)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("EXPIRES")
                                .font(.system(size: min(size.width * 0.028, 10), weight: .medium))
                                .foregroundStyle(card.cardSecondaryTextColor)
                            Text(card.expiry)
                                .font(.system(size: min(size.width * 0.04, 14), weight: .semibold, design: .monospaced))
                                .foregroundStyle(card.cardPrimaryTextColor)
                        }
                    }
                }
                .padding(.horizontal, size.width * 0.07)
                .padding(.bottom, size.width * 0.07)
                .padding(.top, size.width * 0.055)
            }
            .shadow(color: .black.opacity(0.16), radius: 18, x: 0, y: 10)
        }
        .aspectRatio(cardAspectRatio, contentMode: .fit)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }
}

private struct CardBankLogoMarkView: View {
    let card: BankCardMock
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Group {
            if let assetName = card.preferredBankLogoAssetName {
                Image(assetName)
                    .resizable()
                    .interpolation(.high)
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(maxWidth: width, maxHeight: height, alignment: .topLeading)
                    .frame(width: width, height: height, alignment: .topLeading)
                    .offset(y: -3)
            } else if let bankLogoImage = card.bankLogoImage {
                Image(uiImage: bankLogoImage)
                    .resizable()
                    .interpolation(.high)
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(maxWidth: width, maxHeight: height, alignment: .topLeading)
                    .frame(width: width, height: height, alignment: .topLeading)
                    .offset(y: -3)
            } else {
                EmptyView()
            }
        }
    }
}

private struct CardBrandLogoView: View {
    let card: BankCardMock
    let width: CGFloat

    var body: some View {
        if let assetName = brandAssetName {
            Image(assetName)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(width: width, height: max(14, width * 0.34))
                .shadow(color: .black.opacity(card.usesDarkCardText ? 0 : 0.06), radius: 1, x: 0, y: 1)
                .accessibilityLabel(card.brand)
        } else {
            Text(card.brand)
                .font(.system(size: min(width * 0.22, 18), weight: .bold, design: .rounded))
                .foregroundStyle(card.cardInteractiveIconColor)
        }
    }

    private var brandAssetName: String? {
        switch card.brand.uppercased() {
        case "VISA":
            return "VisaLogo"
        case "MASTERCARD":
            return "MasterLogo"
        default:
            return nil
        }
    }
}

private struct BankCardSurfaceBackground: View {
    let card: BankCardMock
    let cornerRadius: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        shape
            .fill(
                LinearGradient(
                    colors: [card.startColor, card.endColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                if let image = card.customArtworkImage {
                    let usesBundledPresetArtwork = (card.gradientPresetID?.hasPrefix("design-") ?? false)

                    GeometryReader { proxy in
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .scaleEffect(usesBundledPresetArtwork ? 1.055 : 1)
                            .clipped()
                            .overlay {
                                // A tiny veil keeps text readable on busy images while preserving the design.
                                (card.usesDarkCardText ? Color.white.opacity(0.04) : Color.black.opacity(0.04))
                            }
                    }
                    .clipShape(shape)
                }
            }
            .clipShape(shape)
    }
}

private struct FlippableCardDetailCardView: View {
    let card: BankCardMock

    @State private var isShowingBack = false

    private var glowColor: Color {
        Color(red: 0.92, green: 0.94, blue: 0.97)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                BankCardMockView(card: card)
                    .opacity(isShowingBack ? 0 : 1)

                BankCardBackFaceView(card: card) {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                        isShowingBack = false
                    }
                }
                .opacity(isShowingBack ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            }
            .rotation3DEffect(
                .degrees(isShowingBack ? 180 : 0),
                axis: (x: 0, y: 1, z: 0),
                perspective: 0.65
            )
            .animation(.spring(response: 0.55, dampingFraction: 0.86), value: isShowingBack)
            .shadow(
                color: glowColor.opacity(isShowingBack ? 0.12 : 0.18),
                radius: isShowingBack ? 14 : 18,
                x: 0,
                y: 6
            )
            .overlay {
                if !isShowingBack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(.clear)
                        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                                isShowingBack = true
                            }
                        }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: isShowingBack ? "lock.shield.fill" : "hand.tap.fill")
                    .font(.caption)
                Text(isShowingBack ? "Secure card details are visible." : "Tap the card to reveal secure details.")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
    }
}

private struct BankCardBackFaceView: View {
    let card: BankCardMock
    let onFlipBack: () -> Void

    @State private var isCVCVisible = false
    @State private var didCopyNumber = false

    private let cardAspectRatio: CGFloat = 1.586

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let primaryText = Color.white.opacity(0.98)
            let secondaryText = Color.white.opacity(0.74)
            let panelFill = Color.black.opacity(0.22)
            let iconTint = Color.white.opacity(0.95)
            let iconBackgroundFill = Color.white.opacity(0.14)

            ZStack {
                BankCardSurfaceBackground(card: card, cornerRadius: 24)

                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .black.opacity(0.34), location: 0.0),
                                .init(color: .black.opacity(0.58), location: 0.46),
                                .init(color: .black.opacity(0.78), location: 1.0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Secure Details")
                                .font(.system(size: min(size.width * 0.05, 18), weight: .semibold))
                                .foregroundStyle(primaryText)
                            Text(card.brand)
                                .font(.system(size: min(size.width * 0.03, 11), weight: .medium))
                                .foregroundStyle(secondaryText)
                        }

                        Spacer()

                        Button(action: onFlipBack) {
                            Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                .font(.system(size: min(size.width * 0.08, 28)))
                                .foregroundStyle(iconTint)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Flip card")
                    }

                    Spacer(minLength: size.height * 0.06)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("CARD NUMBER")
                            .font(.system(size: min(size.width * 0.028, 10), weight: .medium))
                            .foregroundStyle(secondaryText)

                        Button(action: copyCardNumber) {
                            HStack(spacing: 8) {
                                Text(card.formattedFullNumber)
                                    .font(.system(size: min(size.width * 0.044, 15), weight: .semibold, design: .monospaced))
                                    .foregroundStyle(primaryText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.72)

                                Spacer(minLength: 8)

                                Image(systemName: didCopyNumber ? "checkmark.circle.fill" : "doc.on.doc")
                                    .font(.system(size: min(size.width * 0.043, 16), weight: .semibold))
                                    .foregroundStyle(didCopyNumber ? .green : iconTint)
                            }
                            .padding(.horizontal, size.width * 0.04)
                            .padding(.vertical, max(10, size.height * 0.055))
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(panelFill)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Copy card number")

                        HStack(alignment: .top, spacing: 10) {
                            SecureInfoPill(
                                title: "EXP",
                                value: card.expiry,
                                valueColor: primaryText,
                                titleColor: secondaryText,
                                panelFillColor: panelFill,
                                iconTintColor: iconTint,
                                iconBackgroundFillColor: iconBackgroundFill,
                                iconName: nil,
                                iconAction: nil
                            )

                            SecureInfoPill(
                                title: "CVC",
                                value: isCVCVisible ? card.cvc : String(repeating: "*", count: max(3, card.cvc.count)),
                                valueColor: primaryText,
                                titleColor: secondaryText,
                                panelFillColor: panelFill,
                                iconTintColor: iconTint,
                                iconBackgroundFillColor: iconBackgroundFill,
                                iconName: isCVCVisible ? "eye.slash.fill" : "eye.fill",
                                iconAction: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isCVCVisible.toggle()
                                    }
                                }
                            )
                        }

                        if didCopyNumber {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Card number copied")
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(primaryText)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(size.width * 0.07)
            }
            .shadow(color: .black.opacity(0.16), radius: 18, x: 0, y: 10)
        }
        .aspectRatio(cardAspectRatio, contentMode: .fit)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }

    private func copyCardNumber() {
        UIPasteboard.general.string = card.fullNumber

        withAnimation(.easeInOut(duration: 0.18)) {
            didCopyNumber = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
            withAnimation(.easeInOut(duration: 0.18)) {
                didCopyNumber = false
            }
        }
    }
}

private struct SecureInfoPill: View {
    let title: String
    let value: String
    let valueColor: Color
    let titleColor: Color
    let panelFillColor: Color
    let iconTintColor: Color
    let iconBackgroundFillColor: Color
    let iconName: String?
    let iconAction: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(titleColor)

                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    .foregroundStyle(valueColor)
            }

            if let iconName, let iconAction {
                Spacer(minLength: 0)

                Button(action: iconAction) {
                    Image(systemName: iconName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(iconTintColor)
                        .frame(width: 28, height: 28)
                        .background(
                            Circle()
                                .fill(iconBackgroundFillColor)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(panelFillColor)
        )
    }
}

struct CardDetailView: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    let cardID: UUID

    private var card: BankCardMock? {
        appDataStore.cards.first(where: { $0.id == cardID })
    }

    private var recentFeedItems: [TransactionFeedItem] {
        guard let card else { return [] }
        return Array(TransactionsMockTimeline.items(for: card).prefix(5))
    }

    var body: some View {
        Group {
            if let card {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        FlippableCardDetailCardView(card: card)

                        Button {
                            // Placeholder action for future Apple Wallet integration.
                        } label: {
                            HStack(spacing: 10) {
                                Image("AppleWalletIcon")
                                    .resizable()
                                    .renderingMode(.original)
                                    .scaledToFit()
                                    .frame(width: 24, height: 24)

                                Text("Add to Wallet")
                                    .font(.headline.weight(.semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.black.opacity(0.82))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)

                        HStack(alignment: .firstTextBaseline) {
                            Text("Recent Transactions")
                                .font(.title3.weight(.semibold))

                            Spacer()

                            NavigationLink {
                                TransactionsListScreen(scope: .card(cardID))
                            } label: {
                                Text("Show all")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.brandAccent)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.top, 4)

                        VStack(spacing: 10) {
                            ForEach(recentFeedItems) { item in
                                NavigationLink {
                                    TransactionDetailView(item: item)
                                } label: {
                                    TransactionsFeedRow(item: item)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                }
                .background(Color(.systemGroupedBackground))
            } else {
                ContentUnavailableView(
                    "Card Not Found",
                    systemImage: "creditcard.trianglebadge.exclamationmark",
                    description: Text("This card may have been removed.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
            }
        }
        .navigationTitle(card?.nickname ?? "Card")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CardTransactionRow: View {
    let transaction: CardTransaction
    var currency: CardCurrency = .usd

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(transaction.iconColor.opacity(0.15))

                Image(systemName: transaction.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(transaction.iconColor)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(transaction.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(transaction.formattedAmount(currency: currency))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(transaction.amountColor)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}
