import LocalAuthentication
import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    @EnvironmentObject private var appPreferences: AppPreferences
    @Environment(\.scenePhase) private var scenePhase

    @State private var selectedCardID: UUID?
    @State private var isHomeUnlocked = true
    @State private var isAuthenticatingFaceID = false
    @State private var faceIDErrorMessage: String?
    @State private var didInitializeFaceIDState = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                VStack(alignment: .leading, spacing: 20) {
                    HomeTopHeader()
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity)

                    if let selectedCard {
                        HomeSelectedCardBalanceSection(
                            card: selectedCard,
                            isHidden: appPreferences.hideBalancesOnHome
                        )
                            .padding(.top, 20)
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    HomeCardsSection(cards: cards, selectedCardID: $selectedCardID)

                    if let selectedCard {
                        HomeQuickActionsSection(card: selectedCard)
                            .padding(.horizontal, 16)
                            .transition(.opacity)

                        HomeRecentTransactionsPreviewBlock(card: selectedCard)
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, 0)
                .padding(.bottom, 24)

                HomeBottomFadeOverlay()
                    .allowsHitTesting(false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .ignoresSafeArea(edges: .bottom)

                if shouldShowFaceIDLockOverlay {
                    HomeFaceIDLockOverlay(
                        isAuthenticating: isAuthenticatingFaceID,
                        errorMessage: faceIDErrorMessage,
                        onUnlockTap: requestFaceIDUnlockIfNeeded
                    )
                    .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            initializeFaceIDIfNeeded()
        }
        .onChange(of: appPreferences.loginWithFaceID) { _, isEnabled in
            handleFaceIDPreferenceChange(isEnabled)
        }
        .onChange(of: scenePhase) { _, phase in
            handleScenePhaseChange(phase)
        }
        .animation(.easeInOut(duration: 0.2), value: shouldShowFaceIDLockOverlay)
    }

    private var selectedCard: BankCardMock? {
        if let selectedCardID,
           let selected = cards.first(where: { $0.id == selectedCardID }) {
            return selected
        }
        return cards.first
    }

    private var cards: [BankCardMock] {
        appDataStore.cards
    }

    private var shouldShowFaceIDLockOverlay: Bool {
        appPreferences.loginWithFaceID && !isHomeUnlocked
    }

    private func initializeFaceIDIfNeeded() {
        guard !didInitializeFaceIDState else { return }
        didInitializeFaceIDState = true

        if appPreferences.loginWithFaceID {
            isHomeUnlocked = false
            requestFaceIDUnlockIfNeeded()
        } else {
            isHomeUnlocked = true
        }
    }

    private func handleFaceIDPreferenceChange(_ isEnabled: Bool) {
        faceIDErrorMessage = nil

        if isEnabled {
            isHomeUnlocked = false
            requestFaceIDUnlockIfNeeded()
        } else {
            isHomeUnlocked = true
            isAuthenticatingFaceID = false
        }
    }

    private func handleScenePhaseChange(_ phase: ScenePhase) {
        guard appPreferences.loginWithFaceID else { return }

        switch phase {
        case .background:
            isHomeUnlocked = false
        case .active:
            requestFaceIDUnlockIfNeeded()
        case .inactive:
            break
        @unknown default:
            break
        }
    }

    private func requestFaceIDUnlockIfNeeded() {
        guard appPreferences.loginWithFaceID else { return }
        guard !isHomeUnlocked else { return }
        guard !isAuthenticatingFaceID else { return }

        isAuthenticatingFaceID = true
        faceIDErrorMessage = nil

        Task {
            let result = await FaceIDAuthenticator.authenticate(reason: "Unlock your account")
            await MainActor.run {
                isAuthenticatingFaceID = false
                switch result {
                case .success:
                    isHomeUnlocked = true
                case .failure(let error):
                    isHomeUnlocked = false
                    faceIDErrorMessage = error.localizedDescription
                }
            }
        }
    }
}

private struct HomeTopHeader: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    var body: some View {
        HStack(alignment: .top) {
            NavigationLink {
                SettingsView()
            } label: {
                HomeAccountToolbarButton()
            }
            .buttonStyle(.plain)

            Spacer(minLength: 12)

            NavigationLink {
                NotificationsView()
            } label: {
                HomeNotificationsToolbarButton(showsUnreadDot: appDataStore.hasUnreadNotifications)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct HomeCardsSection: View {
    let cards: [BankCardMock]
    @Binding var selectedCardID: UUID?

    private let horizontalPadding: CGFloat = 16
    private let cardSpacing: CGFloat = 12
    private let cardAspectRatio: CGFloat = 1.586
    private let cardGlowColor = Color(red: 0.92, green: 0.94, blue: 0.97)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GeometryReader { proxy in
                let availableWidth = proxy.size.width
                let cardWidth = min(availableWidth - (horizontalPadding * 2) - 48, 360)
                let cardHeight = cardWidth / cardAspectRatio

                ScrollView(.horizontal) {
                    LazyHStack(spacing: cardSpacing) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                            let selectedIndex = currentSelectedIndex(in: cards)
                            let distance = CGFloat(index - selectedIndex)
                            let isSelected = selectedCardID == card.id

                            NavigationLink {
                                CardDetailView(cardID: card.id)
                            } label: {
                                BankCardMockView(card: card)
                            }
                            .buttonStyle(.plain)
                            .frame(width: cardWidth, height: cardHeight)
                            .scaleEffect(isSelected ? 1.0 : 0.92)
                            .rotation3DEffect(
                                .degrees(Double(distance) * -8),
                                axis: (x: 0, y: 1, z: 0),
                                perspective: 0.75
                            )
                            .offset(y: isSelected ? 0 : 8)
                            .opacity(isSelected ? 1.0 : 0.95)
                            .shadow(
                                color: .black.opacity(isSelected ? 0.14 : 0.08),
                                radius: isSelected ? 18 : 10,
                                x: 0,
                                y: isSelected ? 12 : 6
                            )
                            .shadow(
                                color: isSelected ? cardGlowColor.opacity(0.12) : .clear,
                                radius: isSelected ? 6 : 0,
                                x: 0,
                                y: isSelected ? 1 : 0
                            )
                            .overlay {
                                if isSelected {
                                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                                        .stroke(cardGlowColor.opacity(0.16), lineWidth: 0.8)
                                        .blur(radius: 0.6)
                                        .padding(1)
                                }
                            }
                            .zIndex(isSelected ? 10 : 0)
                            .id(card.id)
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, 6)
                    .padding(.bottom, 10)
                }
                .scrollIndicators(.hidden)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $selectedCardID)
                .animation(.spring(response: 0.45, dampingFraction: 0.82), value: selectedCardID)
                .onAppear {
                    if selectedCardID == nil {
                        selectedCardID = cards.first?.id
                    }
                }
                .onChange(of: cards.map(\.id)) { oldIDs, newIDs in
                    guard !newIDs.isEmpty else {
                        selectedCardID = nil
                        return
                    }

                    if let currentID = selectedCardID, newIDs.contains(currentID) {
                        // If a new card is inserted at the front, focus it immediately.
                        if newIDs.count > oldIDs.count,
                           let newFirstID = newIDs.first,
                           oldIDs.first != newFirstID {
                            selectedCardID = newFirstID
                        }
                    } else {
                        selectedCardID = newIDs.first
                    }
                }
            }
            .frame(height: 240)

            HStack(spacing: 8) {
                ForEach(cards) { card in
                    Capsule(style: .continuous)
                        .fill(selectedCardID == card.id ? Color.white : Color.gray.opacity(0.25))
                        .frame(width: selectedCardID == card.id ? 20 : 8, height: 8)
                        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: selectedCardID)
                }
            }
            .padding(.horizontal, horizontalPadding)

        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func currentSelectedIndex(in cards: [BankCardMock]) -> Int {
        guard let selectedCardID,
              let index = cards.firstIndex(where: { $0.id == selectedCardID }) else {
            return 0
        }
        return index
    }

}

private struct HomeSelectedCardBalanceSection: View {
    let card: BankCardMock
    let isHidden: Bool

    @State private var displayedCard: BankCardMock
    @State private var amountOpacity: Double = 1
    @State private var amountOffsetY: CGFloat = 0
    @State private var amountBlur: CGFloat = 0
    @State private var amountScale: CGFloat = 1
    @State private var transitionTask: Task<Void, Never>?

    init(card: BankCardMock, isHidden: Bool) {
        self.card = card
        self.isHidden = isHidden
        _displayedCard = State(initialValue: card)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Balance")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                Text(isHidden ? "••••••••" : displayedCard.formattedBalance)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .contentTransition(.opacity)
                    .opacity(amountOpacity)
                    .scaleEffect(amountScale)
                    .offset(y: amountOffsetY)
                    .blur(radius: amountBlur)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .onChange(of: card.id) { _, _ in
            animateBalanceSwitch(to: card)
        }
        .onChange(of: card.balance) { _, _ in
            if displayedCard.id == card.id {
                displayedCard = card
            }
        }
        .onChange(of: card.currency) { _, _ in
            if displayedCard.id == card.id {
                displayedCard = card
            }
        }
        .onDisappear {
            transitionTask?.cancel()
        }
    }

    private func animateBalanceSwitch(to newCard: BankCardMock) {
        guard displayedCard.id != newCard.id else { return }

        transitionTask?.cancel()
        transitionTask = Task { @MainActor in
            withAnimation(.easeIn(duration: 0.14)) {
                amountOpacity = 0
                amountOffsetY = -10
                amountBlur = 5
                amountScale = 0.985
            }

            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }

            displayedCard = newCard
            amountOffsetY = 12
            amountBlur = 4
            amountScale = 1.02

            withAnimation(.spring(response: 0.46, dampingFraction: 0.84)) {
                amountOpacity = 1
                amountOffsetY = 0
                amountBlur = 0
                amountScale = 1
            }
        }
    }
}

private struct HomeQuickActionsSection: View {
    let card: BankCardMock
    @State private var selectedAction: HomeQuickActionDestination?
    private let quickActionSheetBaseFraction: CGFloat = 0.66
    private let quickActionSheetExtraHeight: CGFloat = 70

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            HomeQuickActionCircleButton(
                title: "Transfer",
                icon: "arrow.left.arrow.right",
                tint: .white
            ) {
                selectedAction = .transfer
            }

            HomeQuickActionCircleButton(
                title: "Pay Bill",
                icon: "doc.text",
                tint: .white
            ) {
                selectedAction = .payBill
            }

            HomeQuickActionCircleButton(
                title: "Top Up",
                icon: "plus",
                tint: .white
            ) {
                selectedAction = .topUp
            }

            HomeQuickActionCircleButton(
                title: "Statement",
                icon: "list.bullet.rectangle",
                tint: .white
            ) {
                selectedAction = .statement
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .sheet(item: $selectedAction) { destination in
            NavigationStack {
                switch destination {
                case .transfer:
                    TransferQuickActionSheet(cardID: card.id)
                case .payBill:
                    PayBillQuickActionSheet(cardID: card.id)
                case .topUp:
                    TopUpQuickActionSheet(cardID: card.id)
                case .statement:
                    StatementQuickActionSheet(card: card)
                }
            }
            .presentationDetents([
                .height((UIScreen.main.bounds.height * quickActionSheetBaseFraction) + quickActionSheetExtraHeight)
            ])
            .presentationDragIndicator(.visible)
        }
    }
}

private struct HomeQuickActionCircleButton: View {
    let title: String
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    Circle()
                        .fill(Color(.secondarySystemGroupedBackground))

                    Circle()
                        .strokeBorder(tint.opacity(0.14), lineWidth: 1)

                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: 54, height: 54)

                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 26, alignment: .top)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .buttonStyle(.plain)
    }
}

private enum HomeQuickActionDestination: String, Identifiable {
    case transfer = "Transfer"
    case payBill = "Pay Bill"
    case topUp = "Top Up"
    case statement = "Statement"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .transfer:
            return "arrow.left.arrow.right"
        case .payBill:
            return "doc.text"
        case .topUp:
            return "plus"
        case .statement:
            return "list.bullet.rectangle"
        }
    }

    var description: String {
        "\(rawValue) sheet placeholder. We'll add full flow next."
    }
}

private struct HomeQuickActionSheet: View {
    let destination: HomeQuickActionDestination
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.brandAccent.opacity(0.14))

                    Image(systemName: destination.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Color.brandAccent)
                }
                .frame(width: 42, height: 42)

                Text(destination.rawValue)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)
            }

            Text(destination.description)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(destination.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close") {
                    dismiss()
                }
            }
        }
    }
}

private enum StatementPeriodPreset: String, CaseIterable, Identifiable {
    case last7Days
    case last30Days
    case last90Days
    case thisMonth

    var id: String { rawValue }

    var title: String {
        switch self {
        case .last7Days:
            return "7 days"
        case .last30Days:
            return "30 days"
        case .last90Days:
            return "90 days"
        case .thisMonth:
            return "This month"
        }
    }

    func dateInterval(relativeTo referenceDate: Date = Date()) -> DateInterval {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: referenceDate)
        let end = referenceDate

        let start: Date
        switch self {
        case .last7Days:
            start = calendar.date(byAdding: .day, value: -6, to: startOfToday) ?? startOfToday
        case .last30Days:
            start = calendar.date(byAdding: .day, value: -29, to: startOfToday) ?? startOfToday
        case .last90Days:
            start = calendar.date(byAdding: .day, value: -89, to: startOfToday) ?? startOfToday
        case .thisMonth:
            let components = calendar.dateComponents([.year, .month], from: referenceDate)
            start = calendar.date(from: components) ?? startOfToday
        }

        return DateInterval(start: start, end: end)
    }

    func rangeLabel(relativeTo referenceDate: Date = Date()) -> String {
        let interval = dateInterval(relativeTo: referenceDate)
        return "\(StatementDateFormatter.pdfDate.string(from: interval.start)) - \(StatementDateFormatter.pdfDate.string(from: interval.end))"
    }
}

private struct StatementQuickActionSheet: View {
    let card: BankCardMock

    @Environment(\.dismiss) private var dismiss

    @State private var selectedPeriod: StatementPeriodPreset = .last30Days
    @State private var isGeneratingPDF = false
    @State private var generatedPDFURL: URL?
    @State private var generatedAt: Date?
    @State private var generationErrorMessage: String?

    private var filteredTransactions: [CardTransaction] {
        let interval = selectedPeriod.dateInterval()
        return card.recentTransactions
            .filter { interval.contains($0.date) }
            .sorted { $0.date > $1.date }
    }

    private var incomeTotal: Decimal {
        filteredTransactions
            .filter(\.isIncome)
            .reduce(Decimal(0)) { partialResult, item in
                partialResult + item.amount
            }
    }

    private var expenseTotal: Decimal {
        filteredTransactions
            .filter { !$0.isIncome }
            .reduce(Decimal(0)) { partialResult, item in
                partialResult + item.amount
            }
    }

    private var expenseSigned: Decimal {
        expenseTotal * -1
    }

    private var netTotal: Decimal {
        incomeTotal - expenseTotal
    }

    var body: some View {
        ScrollView {
            if let generatedPDFURL, let generatedAt {
                VStack(spacing: 20) {
                    Spacer(minLength: 36)

                    SheetSuccessStateView(
                        title: "Statement Ready",
                        message: StatementDateFormatter.generated.string(from: generatedAt)
                    )

                    ShareLink(item: generatedPDFURL) {
                        HStack(spacing: 10) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Share PDF")
                                .font(.headline.weight(.semibold))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .padding(.horizontal, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    Text(generatedPDFURL.lastPathComponent)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                }
                .frame(maxWidth: .infinity, minHeight: 420)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Statement")
                            .font(.title3.weight(.semibold))

                        Text("\(card.nickname)  •••• \(card.last4)")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Period")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(StatementPeriodPreset.allCases) { period in
                                    Button {
                                        selectedPeriod = period
                                    } label: {
                                        Text(period.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(selectedPeriod == period ? Color.black : Color.primary)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule(style: .continuous)
                                                    .fill(selectedPeriod == period ? SheetSelectionStyle.activeFill : Color(.secondarySystemGroupedBackground))
                                            )
                                            .overlay(
                                                Capsule(style: .continuous)
                                                    .strokeBorder(
                                                        selectedPeriod == period ? SheetSelectionStyle.activeBorder : SheetSelectionStyle.inactiveBorder,
                                                        lineWidth: 1
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text(selectedPeriod.rangeLabel())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 10) {
                        StatementSummaryRow(
                            title: "Transactions",
                            value: "\(filteredTransactions.count)"
                        )
                        StatementSummaryRow(
                            title: "Income",
                            value: CurrencyAmountFormatter.format(incomeTotal, currency: card.currency)
                        )
                        StatementSummaryRow(
                            title: "Expense",
                            value: CurrencyAmountFormatter.format(expenseSigned, currency: card.currency)
                        )
                        StatementSummaryRow(
                            title: "Net",
                            value: CurrencyAmountFormatter.format(netTotal, currency: card.currency)
                        )
                    }

                    SheetPrimaryActionButton(
                        title: isGeneratingPDF ? "Generating..." : "Generate Statement PDF",
                        icon: "doc.badge.arrow.down",
                        isLoading: isGeneratingPDF,
                        isDisabled: isGeneratingPDF,
                        action: generateStatementPDF
                    )

                    if let generationErrorMessage {
                        Text(generationErrorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Statement")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close") {
                    dismiss()
                }
            }
        }
        .onChange(of: selectedPeriod) { _, _ in
            generatedPDFURL = nil
            generatedAt = nil
            generationErrorMessage = nil
        }
    }

    @MainActor
    private func generateStatementPDF() {
        guard !isGeneratingPDF else { return }

        let period = selectedPeriod
        let transactions = filteredTransactions
        let currentCard = card

        isGeneratingPDF = true
        generatedPDFURL = nil
        generatedAt = nil
        generationErrorMessage = nil

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)

            do {
                let url = try StatementPDFBuilder.generate(
                    card: currentCard,
                    period: period,
                    transactions: transactions
                )

                generatedPDFURL = url
                generatedAt = Date()
            } catch {
                generationErrorMessage = "Could not generate statement PDF. Please try again."
            }

            isGeneratingPDF = false
        }
    }
}

private struct StatementSummaryRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private enum QuickAmountPreset {
    static let transfer: [Decimal] = [20, 50, 100, 200, 500]
    static let payBill: [Decimal] = [20, 50, 100, 200, 350]
    static let topUp: [Decimal] = [50, 100, 250, 500, 1000]
}

private enum SheetSelectionStyle {
    static let activeFill = Color(red: 0.94, green: 0.94, blue: 0.95)
    static let activeBorder = Color.white.opacity(0.96)
    static let inactiveBorder = Color.white.opacity(0.08)
}

private struct QuickAmountChip: View {
    let amount: Decimal
    let currency: CardCurrency
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            Text(CurrencyAmountFormatter.format(amount, currency: currency))
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? Color.black : Color.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? SheetSelectionStyle.activeFill : Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(
                            isSelected ? SheetSelectionStyle.activeBorder : SheetSelectionStyle.inactiveBorder,
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

private struct QuickActionCardContextBadge: View {
    let card: BankCardMock

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "creditcard.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.brandAccent)

            Text("\(card.nickname)  •••• \(card.last4)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct SheetPrimaryActionButton: View {
    let title: String
    let icon: String?
    let isLoading: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.black)
                        .scaleEffect(0.95)
                } else if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.black)
                }

                Text(title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.black)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.75 : 1)
    }
}

private struct SheetSuccessStateView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56, weight: .semibold))
                .foregroundStyle(.green)

            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

private enum TransferDestinationMode: String, CaseIterable, Identifiable {
    case ownCards = "Between my cards"
    case otherPerson = "To other person"

    var id: String { rawValue }
}

private struct TransferCardChip: View {
    let card: BankCardMock
    let isSelected: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(card.nickname)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isSelected ? Color.black.opacity(0.9) : Color.primary)
                    .lineLimit(1)
                Text("•••• \(card.last4) • \(card.currency.displayTitle)")
                    .font(.caption2)
                    .foregroundStyle(isSelected ? Color.black.opacity(0.64) : .secondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .frame(minWidth: 128, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? SheetSelectionStyle.activeFill : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(
                        isSelected ? SheetSelectionStyle.activeBorder : SheetSelectionStyle.inactiveBorder,
                        lineWidth: 1
                    )
            )
            .overlay(alignment: .topTrailing) {
                if !isEnabled {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(6)
                }
            }
            .opacity(isEnabled ? 1 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

private struct TransferQuickActionSheet: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID

    @State private var mode: TransferDestinationMode = .ownCards
    @State private var fromCardID: UUID
    @State private var toCardID: UUID?
    @State private var recipientCardDigits: String = ""
    @State private var amount: Decimal = 0
    @State private var isProcessing = false
    @State private var successMessage: String?
    @State private var errorMessage: String?

    init(cardID: UUID) {
        self.cardID = cardID
        _fromCardID = State(initialValue: cardID)
    }

    private var fromCard: BankCardMock? {
        appDataStore.cards.first(where: { $0.id == fromCardID })
    }

    private var selectedToCard: BankCardMock? {
        guard let toCardID else { return nil }
        return appDataStore.cards.first(where: { $0.id == toCardID })
    }

    private var toCardCandidates: [BankCardMock] {
        appDataStore.cards.filter { $0.id != fromCardID }
    }

    private var submitButtonTitle: String {
        if isProcessing { return "Processing..." }
        switch mode {
        case .ownCards:
            return "Transfer Between Cards"
        case .otherPerson:
            return "Send to Card"
        }
    }

    private var submitButtonIcon: String {
        switch mode {
        case .ownCards:
            return "arrow.left.arrow.right"
        case .otherPerson:
            return "paperplane.fill"
        }
    }

    private var isSubmitDisabled: Bool {
        guard !isProcessing else { return true }
        guard amount > 0 else { return true }
        guard let fromCard else { return true }
        guard fromCard.balance >= amount else { return true }

        switch mode {
        case .ownCards:
            guard let selectedToCard else { return true }
            return selectedToCard.currency != fromCard.currency
        case .otherPerson:
            return recipientCardDigits.count < 12
        }
    }

    var body: some View {
        ScrollView {
            if let successMessage {
                VStack(spacing: 24) {
                    Spacer(minLength: 36)

                    SheetSuccessStateView(
                        title: "Transfer Complete",
                        message: successMessage
                    )

                    SheetPrimaryActionButton(
                        title: "Done",
                        icon: nil,
                        isLoading: false,
                        isDisabled: false
                    ) {
                        dismiss()
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 420)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Transfer")
                            .font(.title3.weight(.semibold))

                        Picker("Transfer Mode", selection: $mode) {
                            ForEach(TransferDestinationMode.allCases) { destinationMode in
                                Text(destinationMode.rawValue).tag(destinationMode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    if mode == .ownCards {
                        ownCardsTransferContent
                    } else {
                        otherPersonTransferContent
                    }

                    SheetPrimaryActionButton(
                        title: submitButtonTitle,
                        icon: submitButtonIcon,
                        isLoading: isProcessing,
                        isDisabled: isSubmitDisabled,
                        action: submitTransfer
                    )

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Transfer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close") {
                    dismiss()
                }
            }
        }
        .onAppear {
            ensureValidToCardSelection()
        }
        .onChange(of: fromCardID) { _, _ in
            ensureValidToCardSelection()
            successMessage = nil
            errorMessage = nil
        }
        .onChange(of: mode) { _, _ in
            successMessage = nil
            errorMessage = nil
        }
    }

    @ViewBuilder
    private var ownCardsTransferContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("From")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(appDataStore.cards) { card in
                        TransferCardChip(
                            card: card,
                            isSelected: card.id == fromCardID,
                            isEnabled: true
                        ) {
                            fromCardID = card.id
                        }
                    }
                }
            }
        }

        VStack(alignment: .leading, spacing: 8) {
            Text("To")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(toCardCandidates) { card in
                        let isCompatible = card.currency == fromCard?.currency
                        TransferCardChip(
                            card: card,
                            isSelected: card.id == toCardID,
                            isEnabled: isCompatible
                        ) {
                            if isCompatible {
                                toCardID = card.id
                            }
                        }
                    }
                }
            }

            Text("Only cards with the same currency can be selected.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        amountInputSection
    }

    @ViewBuilder
    private var otherPersonTransferContent: some View {
        if let fromCard {
            QuickActionCardContextBadge(card: fromCard)
        }

        VStack(alignment: .leading, spacing: 8) {
            Text("Recipient Card Number")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField("0000 0000 0000 0000", text: recipientCardNumberBinding)
                .keyboardType(.numberPad)
                .font(.title3.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
                .textInputAutocapitalization(.never)
        }

        amountInputSection
    }

    @ViewBuilder
    private var amountInputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Amount")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(
                "0.00",
                value: $amount,
                format: .number
                    .grouping(.never)
                    .precision(.fractionLength(0...2))
                    .locale(Locale(identifier: "en_US_POSIX"))
            )
            .keyboardType(.decimalPad)
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .monospacedDigit()
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )

            if let currency = fromCard?.currency {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(QuickAmountPreset.transfer, id: \.self) { value in
                            QuickAmountChip(
                                amount: value,
                                currency: currency,
                                isSelected: amount == value
                            ) {
                                amount = value
                            }
                        }
                    }
                }
            }
        }
    }

    private var recipientCardNumberBinding: Binding<String> {
        Binding(
            get: { groupedCardNumber(from: recipientCardDigits) },
            set: { newValue in
                recipientCardDigits = String(newValue.filter(\.isNumber).prefix(19))
            }
        )
    }

    private func groupedCardNumber(from digits: String) -> String {
        let cleanDigits = String(digits.filter(\.isNumber).prefix(19))
        return stride(from: 0, to: cleanDigits.count, by: 4).map { startIndex in
            let start = cleanDigits.index(cleanDigits.startIndex, offsetBy: startIndex)
            let end = cleanDigits.index(start, offsetBy: 4, limitedBy: cleanDigits.endIndex) ?? cleanDigits.endIndex
            return String(cleanDigits[start..<end])
        }
        .joined(separator: " ")
    }

    private func ensureValidToCardSelection() {
        guard let fromCard else {
            toCardID = nil
            return
        }

        let compatibleCards = appDataStore.cards.filter { card in
            card.id != fromCard.id && card.currency == fromCard.currency
        }

        guard let selectedID = toCardID,
              compatibleCards.contains(where: { $0.id == selectedID }) else {
            toCardID = compatibleCards.first?.id
            return
        }
    }

    @MainActor
    private func submitTransfer() {
        switch mode {
        case .ownCards:
            submitOwnCardsTransfer()
        case .otherPerson:
            submitOtherPersonTransfer()
        }
    }

    @MainActor
    private func submitOwnCardsTransfer() {
        guard !isProcessing else { return }
        guard amount > 0 else { return }
        guard let fromCard, let toCard = selectedToCard else { return }

        guard fromCard.currency == toCard.currency else {
            errorMessage = "Cards must have the same currency."
            successMessage = nil
            return
        }

        guard fromCard.balance >= amount else {
            errorMessage = "Insufficient funds."
            successMessage = nil
            return
        }

        let transferAmount = amount
        let currency = fromCard.currency
        let fromCardID = fromCard.id
        let toCardID = toCard.id
        let fromCardName = fromCard.nickname
        let toCardName = toCard.nickname

        isProcessing = true
        successMessage = nil
        errorMessage = nil

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)

            guard let fromIndex = appDataStore.cardIndex(for: fromCardID),
                  let toIndex = appDataStore.cardIndex(for: toCardID),
                  fromIndex != toIndex else {
                errorMessage = "Cards are unavailable."
                isProcessing = false
                return
            }

            let timestamp = Date()
            let outgoing = CardTransaction(
                title: "Transfer Out",
                subtitle: "To \(toCardName)",
                amount: transferAmount,
                isIncome: false,
                icon: "arrow.up.circle.fill",
                iconColor: .orange,
                date: timestamp
            )

            let incoming = CardTransaction(
                title: "Transfer In",
                subtitle: "From \(fromCardName)",
                amount: transferAmount,
                isIncome: true,
                icon: "arrow.down.circle.fill",
                iconColor: .green,
                date: timestamp
            )

            appDataStore.cards[fromIndex].recentTransactions.insert(outgoing, at: 0)
            appDataStore.cards[fromIndex].balance -= transferAmount

            appDataStore.cards[toIndex].recentTransactions.insert(incoming, at: 0)
            appDataStore.cards[toIndex].balance += transferAmount

            successMessage = "Transferred \(CurrencyAmountFormatter.format(transferAmount, currency: currency))."
            amount = 0
            isProcessing = false
        }
    }

    @MainActor
    private func submitOtherPersonTransfer() {
        guard !isProcessing else { return }
        guard amount > 0 else { return }
        guard recipientCardDigits.count >= 12 else {
            errorMessage = "Enter a valid card number."
            successMessage = nil
            return
        }
        guard let fromCard else { return }

        guard fromCard.balance >= amount else {
            errorMessage = "Insufficient funds."
            successMessage = nil
            return
        }

        let transferAmount = amount
        let currency = fromCard.currency
        let sourceCardID = fromCard.id
        let recipientLast4 = String(recipientCardDigits.suffix(4))

        isProcessing = true
        successMessage = nil
        errorMessage = nil

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)

            guard let sourceIndex = appDataStore.cardIndex(for: sourceCardID) else {
                errorMessage = "Card is unavailable."
                isProcessing = false
                return
            }

            let transfer = CardTransaction(
                title: "Transfer",
                subtitle: "Card •••• \(recipientLast4)",
                amount: transferAmount,
                isIncome: false,
                icon: "arrow.up.right.circle.fill",
                iconColor: .orange,
                date: Date()
            )

            appDataStore.cards[sourceIndex].recentTransactions.insert(transfer, at: 0)
            appDataStore.cards[sourceIndex].balance -= transferAmount

            successMessage = "Sent \(CurrencyAmountFormatter.format(transferAmount, currency: currency))."
            amount = 0
            isProcessing = false
        }
    }
}

private struct PayBillQuickActionSheet: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID

    @State private var amount: Decimal = 0
    @State private var selectedBiller: BillerPreset = .electricity
    @State private var selectedCategory: BillCategory = .utilities
    @State private var reference: String = ""
    @State private var isProcessing = false
    @State private var successMessage: String?
    @State private var errorMessage: String?

    private var currentCard: BankCardMock? {
        appDataStore.cards.first(where: { $0.id == cardID })
    }

    private var payButtonTitle: String {
        isProcessing ? "Processing..." : "Pay Now"
    }

    var body: some View {
        ScrollView {
            if let successMessage {
                VStack(spacing: 24) {
                    Spacer(minLength: 36)

                    SheetSuccessStateView(
                        title: "Payment Complete",
                        message: successMessage
                    )

                    SheetPrimaryActionButton(
                        title: "Done",
                        icon: nil,
                        isLoading: false,
                        isDisabled: false
                    ) {
                        dismiss()
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 420)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Pay Bill")
                            .font(.title3.weight(.semibold))

                        if let currentCard {
                            QuickActionCardContextBadge(card: currentCard)
                        } else {
                            Text("Selected card is unavailable.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Biller")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(BillerPreset.allCases) { biller in
                                    Button {
                                        selectedBiller = biller
                                        selectedCategory = biller.defaultCategory
                                    } label: {
                                        Text(biller.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(selectedBiller == biller ? Color.black : Color.primary)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 7)
                                            .background(
                                                Capsule(style: .continuous)
                                                    .fill(selectedBiller == biller ? SheetSelectionStyle.activeFill : Color(.secondarySystemGroupedBackground))
                                            )
                                            .overlay(
                                                Capsule(style: .continuous)
                                                    .strokeBorder(
                                                        selectedBiller == biller ? SheetSelectionStyle.activeBorder : SheetSelectionStyle.inactiveBorder,
                                                        lineWidth: 1
                                                    )
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Category")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Picker("Category", selection: $selectedCategory) {
                            ForEach(BillCategory.allCases) { category in
                                Label(category.title, systemImage: category.icon).tag(category)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Amount")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        TextField(
                            "0.00",
                            value: $amount,
                            format: .number
                                .grouping(.never)
                                .precision(.fractionLength(0...2))
                                .locale(Locale(identifier: "en_US_POSIX"))
                        )
                        .keyboardType(.decimalPad)
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )

                        if let currency = currentCard?.currency {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(QuickAmountPreset.payBill, id: \.self) { value in
                                        QuickAmountChip(
                                            amount: value,
                                            currency: currency,
                                            isSelected: amount == value
                                        ) {
                                            amount = value
                                        }
                                    }
                                }
                            }
                        }
                    }

                    TextField("Reference (optional)", text: $reference)
                        .textInputAutocapitalization(.words)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )

                    SheetPrimaryActionButton(
                        title: payButtonTitle,
                        icon: "paperplane.fill",
                        isLoading: isProcessing,
                        isDisabled: isProcessing || amount <= 0 || currentCard == nil,
                        action: submitPayment
                    )

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Pay Bill")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close") {
                    dismiss()
                }
            }
        }
    }

    @MainActor
    private func submitPayment() {
        guard !isProcessing else { return }
        guard amount > 0 else { return }

        guard let cardIndex = appDataStore.cardIndex(for: cardID) else {
            errorMessage = "Card is unavailable."
            return
        }

        let currentBalance = appDataStore.cards[cardIndex].balance
        guard currentBalance >= amount else {
            errorMessage = "Insufficient funds."
            successMessage = nil
            return
        }

        let paidAmount = amount
        let currency = appDataStore.cards[cardIndex].currency
        let title = selectedBiller.title
        let subtitle = reference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? selectedCategory.title
            : reference.trimmingCharacters(in: .whitespacesAndNewlines)
        let icon = selectedCategory.icon
        let iconColor = selectedCategory.color

        isProcessing = true
        successMessage = nil
        errorMessage = nil

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_200_000_000)

            guard let latestIndex = appDataStore.cardIndex(for: cardID) else {
                errorMessage = "Card is unavailable."
                isProcessing = false
                return
            }

            let newTransaction = CardTransaction(
                title: title,
                subtitle: subtitle,
                amount: paidAmount,
                isIncome: false,
                icon: icon,
                iconColor: iconColor,
                date: Date()
            )

            appDataStore.cards[latestIndex].recentTransactions.insert(newTransaction, at: 0)
            appDataStore.cards[latestIndex].balance -= paidAmount

            successMessage = "Paid \(CurrencyAmountFormatter.format(paidAmount, currency: currency))."
            amount = 0
            reference = ""
            isProcessing = false
        }
    }
}

private struct TopUpQuickActionSheet: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    @Environment(\.dismiss) private var dismiss

    let cardID: UUID

    @State private var amount: Decimal = 0
    @State private var source: TopUpSource = .bankTransfer
    @State private var note: String = ""
    @State private var isProcessing = false
    @State private var successMessage: String?
    @State private var errorMessage: String?

    private var currentCard: BankCardMock? {
        appDataStore.cards.first(where: { $0.id == cardID })
    }

    private var topUpButtonTitle: String {
        isProcessing ? "Processing..." : "Top Up Balance"
    }

    var body: some View {
        ScrollView {
            if let successMessage {
                VStack(spacing: 24) {
                    Spacer(minLength: 36)

                    SheetSuccessStateView(
                        title: "Top Up Complete",
                        message: successMessage
                    )

                    SheetPrimaryActionButton(
                        title: "Done",
                        icon: nil,
                        isLoading: false,
                        isDisabled: false
                    ) {
                        dismiss()
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 420)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            } else {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Top Up")
                            .font(.title3.weight(.semibold))

                        if let currentCard {
                            QuickActionCardContextBadge(card: currentCard)
                        } else {
                            Text("Selected card is unavailable.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Source")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(TopUpSource.allCases) { currentSource in
                                    Button {
                                        source = currentSource
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: currentSource.icon)
                                                .font(.system(size: 12, weight: .semibold))
                                            Text(currentSource.title)
                                                .font(.caption.weight(.semibold))
                                        }
                                        .foregroundStyle(source == currentSource ? Color.black : Color.primary)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(source == currentSource ? SheetSelectionStyle.activeFill : Color(.secondarySystemGroupedBackground))
                                        )
                                        .overlay(
                                            Capsule(style: .continuous)
                                                .strokeBorder(
                                                    source == currentSource ? SheetSelectionStyle.activeBorder : SheetSelectionStyle.inactiveBorder,
                                                    lineWidth: 1
                                                )
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Amount")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        TextField(
                            "0.00",
                            value: $amount,
                            format: .number
                                .grouping(.never)
                                .precision(.fractionLength(0...2))
                                .locale(Locale(identifier: "en_US_POSIX"))
                        )
                        .keyboardType(.decimalPad)
                        .font(.title3.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )

                        if let currency = currentCard?.currency {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(QuickAmountPreset.topUp, id: \.self) { value in
                                        QuickAmountChip(
                                            amount: value,
                                            currency: currency,
                                            isSelected: amount == value
                                        ) {
                                            amount = value
                                        }
                                    }
                                }
                            }
                        }
                    }

                    TextField("Note (optional)", text: $note)
                        .textInputAutocapitalization(.sentences)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))
                        )

                    SheetPrimaryActionButton(
                        title: topUpButtonTitle,
                        icon: "arrow.down.circle.fill",
                        isLoading: isProcessing,
                        isDisabled: isProcessing || amount <= 0 || currentCard == nil,
                        action: submitTopUp
                    )

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Top Up")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Close") {
                    dismiss()
                }
            }
        }
    }

    @MainActor
    private func submitTopUp() {
        guard !isProcessing else { return }
        guard amount > 0 else { return }

        guard let cardIndex = appDataStore.cardIndex(for: cardID) else {
            errorMessage = "Card is unavailable."
            return
        }

        let topUpAmount = amount
        let currency = appDataStore.cards[cardIndex].currency
        let subtitle = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? source.subtitle
            : note.trimmingCharacters(in: .whitespacesAndNewlines)

        isProcessing = true
        successMessage = nil
        errorMessage = nil

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_100_000_000)

            guard let latestIndex = appDataStore.cardIndex(for: cardID) else {
                errorMessage = "Card is unavailable."
                isProcessing = false
                return
            }

            let newTransaction = CardTransaction(
                title: source.transactionTitle,
                subtitle: subtitle,
                amount: topUpAmount,
                isIncome: true,
                icon: source.icon,
                iconColor: source.color,
                date: Date()
            )

            appDataStore.cards[latestIndex].recentTransactions.insert(newTransaction, at: 0)
            appDataStore.cards[latestIndex].balance += topUpAmount

            successMessage = "Added \(CurrencyAmountFormatter.format(topUpAmount, currency: currency))."
            amount = 0
            note = ""
            isProcessing = false
        }
    }
}

private enum BillCategory: String, CaseIterable, Identifiable {
    case utilities
    case internet
    case mobile
    case streaming
    case insurance
    case rent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .utilities:
            return "Utilities"
        case .internet:
            return "Internet"
        case .mobile:
            return "Mobile"
        case .streaming:
            return "Streaming"
        case .insurance:
            return "Insurance"
        case .rent:
            return "Rent"
        }
    }

    var icon: String {
        switch self {
        case .utilities:
            return "bolt.fill"
        case .internet:
            return "wifi"
        case .mobile:
            return "iphone"
        case .streaming:
            return "tv.fill"
        case .insurance:
            return "shield.fill"
        case .rent:
            return "house.fill"
        }
    }

    var color: Color {
        switch self {
        case .utilities:
            return .yellow
        case .internet:
            return .teal
        case .mobile:
            return .blue
        case .streaming:
            return .red
        case .insurance:
            return .indigo
        case .rent:
            return .orange
        }
    }
}

private enum BillerPreset: String, CaseIterable, Identifiable {
    case electricity
    case water
    case mobile
    case internet
    case netflix
    case rent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .electricity:
            return "Electricity"
        case .water:
            return "Water"
        case .mobile:
            return "Mobile Plan"
        case .internet:
            return "Home Internet"
        case .netflix:
            return "Netflix"
        case .rent:
            return "Apartment Rent"
        }
    }

    var defaultCategory: BillCategory {
        switch self {
        case .electricity, .water:
            return .utilities
        case .mobile:
            return .mobile
        case .internet:
            return .internet
        case .netflix:
            return .streaming
        case .rent:
            return .rent
        }
    }
}

private enum TopUpSource: String, CaseIterable, Identifiable {
    case bankTransfer
    case applePay
    case cashDeposit
    case salary

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bankTransfer:
            return "Transfer"
        case .applePay:
            return "Apple Pay"
        case .cashDeposit:
            return "Cash"
        case .salary:
            return "Salary"
        }
    }

    var subtitle: String {
        switch self {
        case .bankTransfer:
            return "Bank transfer"
        case .applePay:
            return "Wallet funding"
        case .cashDeposit:
            return "ATM cash in"
        case .salary:
            return "Payroll"
        }
    }

    var transactionTitle: String {
        switch self {
        case .salary:
            return "Salary"
        case .cashDeposit:
            return "Cash Deposit"
        case .applePay:
            return "Top Up"
        case .bankTransfer:
            return "Transfer In"
        }
    }

    var icon: String {
        switch self {
        case .bankTransfer:
            return "arrow.left.arrow.right"
        case .applePay:
            return "wallet.pass.fill"
        case .cashDeposit:
            return "banknote.fill"
        case .salary:
            return "briefcase.fill"
        }
    }

    var color: Color {
        switch self {
        case .bankTransfer:
            return .blue
        case .applePay:
            return .mint
        case .cashDeposit:
            return .orange
        case .salary:
            return .green
        }
    }
}

private enum StatementPDFBuilder {
    private static let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
    private static let margin: CGFloat = 40
    private static let rowHeight: CGFloat = 24

    static func generate(
        card: BankCardMock,
        period: StatementPeriodPreset,
        transactions: [CardTransaction]
    ) throws -> URL {
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let timestamp = Int(Date().timeIntervalSince1970)
        let safeCardName = sanitizedFilenamePart(card.nickname)
        let fileName = "statement_\(safeCardName)_\(card.last4)_\(timestamp).pdf"
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        try renderer.writePDF(to: outputURL) { context in
            context.beginPage()

            var y: CGFloat = margin
            y = drawHeader(on: context, card: card, period: period, y: y)
            y += 20

            y = drawSummary(on: context, card: card, transactions: transactions, y: y)
            y += 20

            y = drawTableHeader(on: context, y: y)

            if transactions.isEmpty {
                drawText(
                    "No transactions in selected period.",
                    in: CGRect(x: margin, y: y + 8, width: pageRect.width - (margin * 2), height: 20),
                    font: .systemFont(ofSize: 12),
                    color: .black
                )
                drawFooter(on: context)
                return
            }

            let sortedTransactions = transactions.sorted { $0.date > $1.date }
            var currentY = y + 6

            for transaction in sortedTransactions {
                if currentY + rowHeight > pageRect.height - 60 {
                    drawFooter(on: context)
                    context.beginPage()
                    currentY = margin
                    currentY = drawTableHeader(on: context, y: currentY) + 6
                }

                drawTransactionRow(
                    on: context,
                    card: card,
                    transaction: transaction,
                    y: currentY
                )
                currentY += rowHeight
            }

            drawFooter(on: context)
        }

        return outputURL
    }

    private static func drawHeader(
        on context: UIGraphicsPDFRendererContext,
        card: BankCardMock,
        period: StatementPeriodPreset,
        y: CGFloat
    ) -> CGFloat {
        let logoFrame = CGRect(x: pageRect.width - margin - 132, y: y + 2, width: 132, height: 28)
        let hasBankLogo = drawBankLogo(card: card, in: logoFrame)
        let titleMaxWidth = hasBankLogo ? pageRect.width - margin * 2 - logoFrame.width - 12 : pageRect.width - margin * 2

        drawText(
            "Account Statement",
            in: CGRect(x: margin, y: y, width: titleMaxWidth, height: 30),
            font: .boldSystemFont(ofSize: 24),
            color: .black
        )

        drawText(
            "Card: \(card.nickname) •••• \(card.last4)",
            in: CGRect(x: margin, y: y + 34, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 13, weight: .semibold),
            color: .black
        )

        drawText(
            "Period: \(period.rangeLabel())",
            in: CGRect(x: margin, y: y + 54, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 12),
            color: .black
        )

        drawText(
            "Generated: \(StatementDateFormatter.generated.string(from: Date()))",
            in: CGRect(x: margin, y: y + 72, width: pageRect.width - margin * 2, height: 18),
            font: .systemFont(ofSize: 12),
            color: .black
        )

        return y + 92
    }

    private static func drawSummary(
        on context: UIGraphicsPDFRendererContext,
        card: BankCardMock,
        transactions: [CardTransaction],
        y: CGFloat
    ) -> CGFloat {
        let income = transactions
            .filter(\.isIncome)
            .reduce(Decimal(0)) { partialResult, item in partialResult + item.amount }
        let expense = transactions
            .filter { !$0.isIncome }
            .reduce(Decimal(0)) { partialResult, item in partialResult + item.amount }
        let net = income - expense

        drawText(
            "Summary",
            in: CGRect(x: margin, y: y, width: pageRect.width - margin * 2, height: 20),
            font: .boldSystemFont(ofSize: 14),
            color: .black
        )

        let summaryY = y + 24
        drawText(
            "Income: \(CurrencyAmountFormatter.format(income, currency: card.currency))",
            in: CGRect(x: margin, y: summaryY, width: 250, height: 18),
            font: .systemFont(ofSize: 12),
            color: .black
        )

        drawText(
            "Expense: \(CurrencyAmountFormatter.format(expense * -1, currency: card.currency))",
            in: CGRect(x: margin + 200, y: summaryY, width: 250, height: 18),
            font: .systemFont(ofSize: 12),
            color: .black
        )

        drawText(
            "Net: \(CurrencyAmountFormatter.format(net, currency: card.currency))",
            in: CGRect(x: margin + 400, y: summaryY, width: pageRect.width - margin - 400, height: 18),
            font: .boldSystemFont(ofSize: 12),
            color: .black,
            alignment: .right
        )

        return y + 46
    }

    private static func drawTableHeader(
        on context: UIGraphicsPDFRendererContext,
        y: CGFloat
    ) -> CGFloat {
        let headerRect = CGRect(x: margin, y: y, width: pageRect.width - (margin * 2), height: 22)

        context.cgContext.setFillColor(UIColor.secondarySystemFill.cgColor)
        context.cgContext.fill(headerRect)

        drawText("Date", in: CGRect(x: margin + 8, y: y + 4, width: 88, height: 16), font: .boldSystemFont(ofSize: 11), color: .black)
        drawText("Description", in: CGRect(x: margin + 96, y: y + 4, width: 220, height: 16), font: .boldSystemFont(ofSize: 11), color: .black)
        drawText("Type", in: CGRect(x: margin + 324, y: y + 4, width: 70, height: 16), font: .boldSystemFont(ofSize: 11), color: .black)
        drawText("Amount", in: CGRect(x: pageRect.width - margin - 110, y: y + 4, width: 102, height: 16), font: .boldSystemFont(ofSize: 11), color: .black, alignment: .right)

        return y + 22
    }

    private static func drawTransactionRow(
        on context: UIGraphicsPDFRendererContext,
        card: BankCardMock,
        transaction: CardTransaction,
        y: CGFloat
    ) {
        drawText(
            StatementDateFormatter.pdfDate.string(from: transaction.date),
            in: CGRect(x: margin + 8, y: y + 5, width: 84, height: 16),
            font: .systemFont(ofSize: 11),
            color: .black
        )

        drawText(
            transaction.title,
            in: CGRect(x: margin + 96, y: y + 5, width: 220, height: 16),
            font: .systemFont(ofSize: 11, weight: .semibold),
            color: .black
        )

        drawText(
            transaction.isIncome ? "Income" : "Expense",
            in: CGRect(x: margin + 324, y: y + 5, width: 70, height: 16),
            font: .systemFont(ofSize: 11),
            color: .black
        )

        drawText(
            transaction.formattedAmount(currency: card.currency),
            in: CGRect(x: pageRect.width - margin - 110, y: y + 5, width: 102, height: 16),
            font: .systemFont(ofSize: 11, weight: .semibold),
            color: .black,
            alignment: .right
        )

        context.cgContext.setStrokeColor(UIColor.separator.cgColor)
        context.cgContext.setLineWidth(0.5)
        context.cgContext.move(to: CGPoint(x: margin, y: y + rowHeight))
        context.cgContext.addLine(to: CGPoint(x: pageRect.width - margin, y: y + rowHeight))
        context.cgContext.strokePath()
    }

    private static func drawFooter(on context: UIGraphicsPDFRendererContext) {
        drawText(
            "Generated in Monobank Global",
            in: CGRect(x: margin, y: pageRect.height - 30, width: pageRect.width - margin * 2, height: 16),
            font: .systemFont(ofSize: 10),
            color: .black,
            alignment: .center
        )
    }

    @discardableResult
    private static func drawBankLogo(card: BankCardMock, in frame: CGRect) -> Bool {
        let logoImage: UIImage? = {
            if let bank = card.bankIdentity {
                return UIImage(named: bank.blackLogoAssetName) ?? UIImage(named: bank.whiteLogoAssetName)
            }
            if let data = card.bankLogoData {
                return UIImage(data: data)
            }
            return nil
        }()

        guard let logoImage else { return false }

        let imageSize = logoImage.size
        guard imageSize.width > 0, imageSize.height > 0 else { return false }

        let scale = min(frame.width / imageSize.width, frame.height / imageSize.height)
        let drawSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let drawRect = CGRect(
            x: frame.minX + (frame.width - drawSize.width) / 2,
            y: frame.minY + (frame.height - drawSize.height) / 2,
            width: drawSize.width,
            height: drawSize.height
        )

        logoImage.draw(in: drawRect)
        return true
    }

    private static func drawText(
        _ text: String,
        in rect: CGRect,
        font: UIFont,
        color: UIColor,
        alignment: NSTextAlignment = .left
    ) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = alignment
        paragraphStyle.lineBreakMode = .byTruncatingTail

        (text as NSString).draw(
            in: rect,
            withAttributes: [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: paragraphStyle
            ]
        )
    }

    private static func sanitizedFilenamePart(_ value: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let mapped = value.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        let prepared = String(mapped)
        let collapsed = prepared.replacingOccurrences(of: "__+", with: "_", options: .regularExpression)
        return collapsed.trimmingCharacters(in: CharacterSet(charactersIn: "_"))
    }
}

private enum StatementDateFormatter {
    static let generated: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static let pdfDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "MMM d, yyyy"
        return formatter
    }()
}

private struct HomeRecentTransactionsPreviewBlock: View {
    let card: BankCardMock
    @State private var isTransactionsSheetPresented = false
    @State private var displayedCard: BankCardMock
    @State private var blockOpacity: Double = 1
    @State private var blockOffsetY: CGFloat = 0
    @State private var blockBlur: CGFloat = 0
    @State private var blockScale: CGFloat = 1
    @State private var transitionTask: Task<Void, Never>?

    init(card: BankCardMock) {
        self.card = card
        _displayedCard = State(initialValue: card)
    }

    private var previewItems: [TransactionFeedItem] {
        Array(TransactionsMockTimeline.items(for: displayedCard).prefix(5))
    }

    private var transactionsSignature: String {
        card.recentTransactions
            .map { transaction in
                let amount = NSDecimalNumber(decimal: transaction.amount).stringValue
                return [
                    transaction.id.uuidString,
                    transaction.title,
                    transaction.subtitle,
                    amount,
                    transaction.isIncome ? "1" : "0",
                    String(transaction.date.timeIntervalSince1970),
                    transaction.icon
                ]
                .joined(separator: "|")
            }
            .joined(separator: ";")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Recent Transactions")
                    .font(.headline.weight(.semibold))

                Spacer()

                NavigationLink {
                    TransactionsView()
                } label: {
                    Text("Show all")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.brandAccent)
                }
                .buttonStyle(.plain)
            }

            VStack(spacing: 4) {
                ForEach(Array(previewItems.enumerated()), id: \.element.id) { index, item in
                    VStack(spacing: 0) {
                        NavigationLink {
                            TransactionDetailView(item: item)
                        } label: {
                            TransactionsFeedRow(item: item, compact: true)
                        }
                        .buttonStyle(.plain)

                        if index < previewItems.count - 1 {
                            Divider()
                                .padding(.leading, 62)
                                .padding(.trailing, 10)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .opacity(blockOpacity)
        .offset(y: blockOffsetY)
        .blur(radius: blockBlur)
        .scaleEffect(blockScale, anchor: .top)
        .fixedSize(horizontal: false, vertical: true)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .simultaneousGesture(
            DragGesture(minimumDistance: 16)
                .onEnded { value in
                    if value.translation.height < -28 {
                        isTransactionsSheetPresented = true
                    }
                }
        )
        .sheet(isPresented: $isTransactionsSheetPresented) {
            NavigationStack {
                TransactionsListScreen(scope: .card(displayedCard.id))
            }
            .presentationDragIndicator(.visible)
        }
        .onChange(of: card.id) { _, _ in
            animateTransactionsSwitch(to: card)
        }
        .onChange(of: transactionsSignature) { _, _ in
            if displayedCard.id == card.id {
                displayedCard = card
            }
        }
        .onDisappear {
            transitionTask?.cancel()
        }
    }

    private func animateTransactionsSwitch(to newCard: BankCardMock) {
        guard displayedCard.id != newCard.id else { return }

        transitionTask?.cancel()
        transitionTask = Task { @MainActor in
            withAnimation(.easeIn(duration: 0.15)) {
                blockOpacity = 0
                blockOffsetY = 190
                blockBlur = 2
                blockScale = 0.985
            }

            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }

            displayedCard = newCard
            blockOffsetY = 120
            blockBlur = 4
            blockOpacity = 0
            blockScale = 0.99

            // Whole-card comeback with a light "bump" (slight overshoot).
            withAnimation(.spring(response: 0.46, dampingFraction: 0.78)) {
                blockOpacity = 1
                blockOffsetY = -8
                blockBlur = 0
                blockScale = 1
            }

            try? await Task.sleep(nanoseconds: 120_000_000)
            guard !Task.isCancelled else { return }

            withAnimation(.spring(response: 0.34, dampingFraction: 0.92)) {
                blockOffsetY = 0
            }
        }
    }
}

private struct HomeBottomFadeOverlay: View {
    var body: some View {
        let base = Color(.systemGroupedBackground)

        VStack(spacing: 0) {
            LinearGradient(
                stops: [
                    .init(color: base.opacity(0), location: 0.0),
                    .init(color: base.opacity(0.08), location: 0.24),
                    .init(color: base.opacity(0.22), location: 0.46),
                    .init(color: base.opacity(0.48), location: 0.70),
                    .init(color: base.opacity(0.78), location: 0.90),
                    .init(color: base.opacity(0.96), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 160)

            base
                .frame(height: 32)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

@MainActor
private struct HomeAccountToolbarButton: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            ZStack {
                if let uiImage = profileImage {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color.brandAccent, Color.brandAccentSoft],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    Text(appDataStore.profileInitials)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())

            Text(appDataStore.profileTwoLineName)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .lineSpacing(-1)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: true, vertical: true)
        }
        .contentShape(Rectangle())
    }

    private var profileImage: UIImage? {
        guard let data = appDataStore.profileAvatarData else { return nil }
        return UIImage(data: data)
    }
}

private struct HomeNotificationsToolbarButton: View {
    let showsUnreadDot: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "bell.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.primary)
                .frame(width: 32, height: 32)

            if showsUnreadDot {
                Circle()
                    .fill(Color.brandAccent)
                    .frame(width: 8, height: 8)
                    .offset(x: -3, y: 3)
            }
        }
        .contentShape(Rectangle())
    }
}

private struct HomeFaceIDLockOverlay: View {
    let isAuthenticating: Bool
    let errorMessage: String?
    let onUnlockTap: () -> Void

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .opacity(0.96)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.brandAccent.opacity(0.12))

                    Image(systemName: "faceid")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Color.brandAccent)
                }
                .frame(width: 72, height: 72)

                Text("Unlock with Face ID")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)

                Text("Authentication is required to access your account.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if let errorMessage, !errorMessage.isEmpty {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)
                }

                Button {
                    onUnlockTap()
                } label: {
                    HStack(spacing: 8) {
                        if isAuthenticating {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(0.9)
                        } else {
                            Image(systemName: "faceid")
                                .font(.system(size: 16, weight: .semibold))
                        }

                        Text(isAuthenticating ? "Checking..." : "Try Face ID Again")
                            .font(.headline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandAccent)
                .disabled(isAuthenticating)
                .padding(.top, 2)
            }
            .padding(20)
            .frame(maxWidth: 320)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .padding(.horizontal, 24)
        }
    }
}

private enum FaceIDAuthenticator {
    static func authenticate(reason: String) async -> Result<Void, FaceIDAuthError> {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"
        let faceIDUsageDescription = (Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let hasValidFaceIDUsageDescription = faceIDUsageDescription?.isEmpty == false

        var authError: NSError?
        let biometricPolicy: LAPolicy = .deviceOwnerAuthenticationWithBiometrics
        let fallbackPolicy: LAPolicy = .deviceOwnerAuthentication

        let policyToUse: LAPolicy
        if context.canEvaluatePolicy(biometricPolicy, error: &authError) {
            if context.biometryType == .faceID && !hasValidFaceIDUsageDescription {
                if context.canEvaluatePolicy(fallbackPolicy, error: &authError) {
                    policyToUse = fallbackPolicy
                } else {
                    let message = authError?.localizedDescription ?? "Face ID is unavailable on this device."
                    return .failure(FaceIDAuthError(message: message))
                }
            } else {
                policyToUse = biometricPolicy
            }
        } else if context.canEvaluatePolicy(fallbackPolicy, error: &authError) {
            policyToUse = fallbackPolicy
        } else {
            let message = authError?.localizedDescription ?? "Face ID is unavailable on this device."
            return .failure(FaceIDAuthError(message: message))
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(policyToUse, localizedReason: reason) { success, error in
                if success {
                    continuation.resume(returning: .success(()))
                } else {
                    let message = error?.localizedDescription ?? "Authentication failed."
                    continuation.resume(returning: .failure(FaceIDAuthError(message: message)))
                }
            }
        }
    }
}

private struct FaceIDAuthError: LocalizedError {
    let message: String

    var errorDescription: String? {
        message
    }
}
