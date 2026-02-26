import PhotosUI
import SwiftUI
import UIKit

struct CardControlsView: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    var body: some View {
        List {
            Section {
                ForEach($appDataStore.cards) { $card in
                    NavigationLink {
                        CardControlEditorView(card: $card)
                    } label: {
                        CardControlsCardRow(card: card)
                    }
                }
                .onDelete(perform: deleteCards)
                .onMove(perform: moveCards)

                Button {
                    addNewCard()
                } label: {
                    Label("Add New Card", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.brandAccent)
                }
            } footer: {
                Text("Pick a card to edit details, design, and transactions. Swipe left to delete or use Edit to reorder cards.")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Card Controls")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                EditButton()
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    addNewCard()
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private func deleteCards(at offsets: IndexSet) {
        appDataStore.cards.remove(atOffsets: offsets)
    }

    private func moveCards(from source: IndexSet, to destination: Int) {
        appDataStore.cards.move(fromOffsets: source, toOffset: destination)
    }

    private func addNewCard() {
        let nextIndex = appDataStore.cards.count + 1
        let isVisa = nextIndex.isMultiple(of: 2)
        let brand = isVisa ? "VISA" : "MASTERCARD"
        let prefix = isVisa ? "4" : "5"
        let rawDigits = String((Int(Date().timeIntervalSince1970) + nextIndex) % 1_000_000_000_000_000)
        let paddedTail = String(repeating: "0", count: max(0, 15 - rawDigits.count)) + rawDigits
        let fullNumber = prefix + paddedTail
        let last4 = String(fullNumber.suffix(4))

        let trimmedFirst = appDataStore.profileFirstName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLast = appDataStore.profileLastName.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawHolderName = "\(trimmedFirst) \(trimmedLast)"
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        let holderName = rawHolderName.isEmpty ? "ALEX MORGAN" : rawHolderName

        let gradientPresets = CardGradientPreset.presets
        let preset = gradientPresets[nextIndex % gradientPresets.count]

        let newCard = BankCardMock(
            nickname: "New Card \(nextIndex)",
            holderName: holderName,
            last4: last4,
            fullNumber: fullNumber,
            expiry: "12/30",
            cvc: "000",
            brand: brand,
            bankID: "monobank",
            currency: .usd,
            balance: 0,
            startColor: preset.startColor,
            endColor: preset.endColor,
            gradientPresetID: preset.id,
            recentTransactions: []
        )

        appDataStore.cards.insert(newCard, at: 0)
    }
}

private struct CardControlsCardRow: View {
    let card: BankCardMock

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [card.startColor, card.endColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 52, height: 34)
                .overlay {
                    if let image = card.customArtworkImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .overlay(
                    Group {
                        if let logoAssetName = card.preferredBankLogoAssetName {
                            Image(logoAssetName)
                                .resizable()
                                .renderingMode(.original)
                                .interpolation(.high)
                                .scaledToFit()
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                        } else if let logoImage = card.bankLogoImage {
                            Image(uiImage: logoImage)
                                .resizable()
                                .interpolation(.high)
                                .scaledToFit()
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                        } else {
                            Text(card.brand.prefix(1))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(card.cardInteractiveIconColor)
                        }
                    }
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(card.nickname)
                    .font(.subheadline.weight(.semibold))
                Text("\(card.brand) •••• \(card.last4)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(card.formattedBalance)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

private struct CardControlEditorView: View {
    @Binding var card: BankCardMock
    @State private var cardArtworkPickerItem: PhotosPickerItem?
    @State private var isTransactionTemplatePickerPresented = false

    var body: some View {
        Form {
            Section {
                BankCardMockView(card: card)
                    .padding(.vertical, 4)
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            }

            Section("Card Details") {
                TextField("Card Name", text: $card.nickname)
                    .textInputAutocapitalization(.words)

                TextField("Card Holder", text: $card.holderName)
                    .textInputAutocapitalization(.characters)
                    .onChange(of: card.holderName) { _, newValue in
                        card.holderName = newValue.uppercased()
                    }

                TextField(
                    "Balance",
                    value: $card.balance,
                    format: .number
                        .grouping(.never)
                        .precision(.fractionLength(0...2))
                        .locale(Locale(identifier: "en_US_POSIX"))
                )
                .keyboardType(.numbersAndPunctuation)

                Picker("Currency", selection: $card.currency) {
                    ForEach(CardCurrency.allCases) { currency in
                        Text(currency.displayTitle).tag(currency)
                    }
                }

                Picker("Brand", selection: $card.brand) {
                    Text("VISA").tag("VISA")
                    Text("MASTERCARD").tag("MASTERCARD")
                }
                .pickerStyle(.segmented)
            }

            Section {
                Picker("Bank", selection: bankSelection) {
                    Text("None").tag("")
                    ForEach(BankCatalog.all) { bank in
                        Text(bank.name).tag(bank.id)
                    }
                }

                if let bank = BankCatalog.bank(for: card.bankID) {
                    HStack(spacing: 10) {
                        Text("Logo Preview")
                            .foregroundStyle(.secondary)

                        Spacer(minLength: 8)

                        Image(card.usesDarkCardText ? bank.blackLogoAssetName : bank.whiteLogoAssetName)
                            .resizable()
                            .renderingMode(.original)
                            .interpolation(.high)
                            .scaledToFit()
                            .frame(maxWidth: 140, maxHeight: 30, alignment: .trailing)
                    }
                }

                if card.bankLogoData != nil {
                    Button("Remove Legacy Uploaded Logo", role: .destructive) {
                        card.bankLogoData = nil
                    }
                }
            } header: {
                Text("Bank")
            } footer: {
                Text("Select a bank and the card will use white/black logo variants automatically.")
            }

            Section("Secure Fields") {
                TextField("Card Number", text: cardNumberBinding)
                    .keyboardType(.numberPad)
                    .textInputAutocapitalization(.never)

                TextField("Expiry (MM/YY)", text: $card.expiry)
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)

                TextField("CVC", text: $card.cvc)
                    .keyboardType(.numberPad)
                    .textInputAutocapitalization(.never)
                    .onChange(of: card.cvc) { _, newValue in
                        card.cvc = String(newValue.filter(\.isNumber).prefix(4))
                    }
            }

            Section("Custom Card Design") {
                if let cardArtworkPreviewImage {
                    Image(uiImage: cardArtworkPreviewImage)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 140)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                        .padding(.vertical, 2)
                }

                PhotosPicker(selection: $cardArtworkPickerItem, matching: .images) {
                    Label(card.customArtworkData == nil ? "Upload Card Design" : "Replace Card Design", systemImage: "photo.on.rectangle.angled")
                        .foregroundStyle(Color.brandAccent)
                }
                .buttonStyle(.plain)

                if card.customArtworkData != nil {
                    Button("Use Gradient Instead", role: .destructive) {
                        resetToGradientFallback()
                    }
                }

                Text("For light card images, text color switches automatically to dark.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Card Gradient") {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        ForEach(CardGradientPreset.presets) { preset in
                            Button {
                                applyGradientPreset(preset)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [preset.startColor, preset.endColor],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 112, height: 70)
                                        .overlay(alignment: .topTrailing) {
                                            if card.gradientPresetID == preset.id {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 18, weight: .semibold))
                                                    .foregroundStyle(.white)
                                                    .padding(8)
                                            }
                                        }

                                    Text(preset.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        ForEach(CardArtworkPreset.presets) { preset in
                            Button {
                                applyArtworkPreset(preset)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                        .overlay {
                                            Image(preset.assetName)
                                                .resizable()
                                                .renderingMode(.original)
                                                .interpolation(.high)
                                                .scaledToFill()
                                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .frame(width: 112, height: 70)
                                        .overlay(alignment: .topTrailing) {
                                            if card.gradientPresetID == preset.id && card.customArtworkData != nil {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 18, weight: .semibold))
                                                    .foregroundStyle(.white)
                                                    .shadow(color: .black.opacity(0.35), radius: 4, x: 0, y: 1)
                                                    .padding(8)
                                            }
                                        }

                                    Text(preset.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.hidden)
            }

            Section {
                if card.recentTransactions.isEmpty {
                    Text("No transactions yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach($card.recentTransactions) { $transaction in
                        NavigationLink {
                            TransactionEditorView(
                                transaction: $transaction,
                                currency: card.currency
                            )
                        } label: {
                            CardControlTransactionRow(
                                transaction: transaction,
                                currency: card.currency
                            )
                        }
                    }
                    .onDelete { offsets in
                        card.recentTransactions.remove(atOffsets: offsets)
                    }
                }

                Button {
                    isTransactionTemplatePickerPresented = true
                } label: {
                    Label("Add Transaction", systemImage: "plus")
                }
                .foregroundStyle(Color.brandAccent)
            } header: {
                Text("Transactions")
            } footer: {
                Text("Swipe left on a transaction to delete it.")
            }
        }
        .navigationTitle(card.nickname.isEmpty ? "Card" : card.nickname)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: cardArtworkPickerItem) {
            guard let cardArtworkPickerItem else { return }
            if let data = try? await cardArtworkPickerItem.loadTransferable(type: Data.self) {
                card.customArtworkData = data
                card.prefersDarkTextOnCustomArtwork = CardArtworkContrastAnalyzer.prefersDarkText(for: data)
                card.gradientPresetID = CardArtworkPreset.customUploadID
            }
        }
        .sheet(isPresented: $isTransactionTemplatePickerPresented) {
            NavigationStack {
                TransactionTemplatePickerSheet(currency: card.currency) { template in
                    card.recentTransactions.insert(template.makeTransaction(), at: 0)
                }
            }
            .presentationDragIndicator(.visible)
        }
    }

    private var cardNumberBinding: Binding<String> {
        Binding(
            get: { card.formattedFullNumber },
            set: { newValue in
                let digits = String(newValue.filter(\.isNumber).prefix(19))
                card.fullNumber = digits
                card.last4 = String(digits.suffix(4))
            }
        )
    }

    private var cardArtworkPreviewImage: UIImage? {
        guard let data = card.customArtworkData else { return nil }
        return UIImage(data: data)
    }

    private var bankSelection: Binding<String> {
        Binding(
            get: { card.bankID ?? "" },
            set: { newValue in
                card.bankID = newValue.isEmpty ? nil : newValue
            }
        )
    }

    private func applyGradientPreset(_ preset: CardGradientPreset) {
        card.startColor = preset.startColor
        card.endColor = preset.endColor
        card.gradientPresetID = preset.id
        card.customArtworkData = nil
        card.prefersDarkTextOnCustomArtwork = false
    }

    private func applyArtworkPreset(_ preset: CardArtworkPreset) {
        guard let data = CardArtworkPresetImageProcessor.preparedData(fromAssetNamed: preset.assetName) else {
            return
        }

        card.customArtworkData = data
        card.prefersDarkTextOnCustomArtwork = CardArtworkContrastAnalyzer.prefersDarkText(for: data)
        card.gradientPresetID = preset.id
    }

    private func resetToGradientFallback() {
        card.customArtworkData = nil
        card.prefersDarkTextOnCustomArtwork = false

        if let selectedPreset = CardGradientPreset.presets.first(where: { $0.id == card.gradientPresetID }) {
            card.startColor = selectedPreset.startColor
            card.endColor = selectedPreset.endColor
            return
        }

        if let fallback = CardGradientPreset.presets.first {
            card.startColor = fallback.startColor
            card.endColor = fallback.endColor
            card.gradientPresetID = fallback.id
        }
    }
}

private struct CardControlTransactionRow: View {
    let transaction: CardTransaction
    let currency: CardCurrency

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(transaction.iconColor.opacity(0.16))

                Image(systemName: transaction.icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(transaction.iconColor)
            }
            .frame(width: 38, height: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.subheadline.weight(.semibold))
                Text("\(transaction.subtitle) • \(TransactionsDateFormatter.display.string(from: transaction.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Text(transaction.formattedAmount(currency: currency))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(transaction.amountColor)
        }
        .padding(.vertical, 2)
    }
}

private struct TransactionEditorView: View {
    @Binding var transaction: CardTransaction
    let currency: CardCurrency
    @State private var isIconPickerPresented = false

    var body: some View {
        Form {
            Section("Details") {
                TextField("Title", text: $transaction.title)
                    .textInputAutocapitalization(.words)

                TextField("Subtitle", text: $transaction.subtitle)
                    .textInputAutocapitalization(.words)

                TextField(
                    "Amount",
                    value: $transaction.amount,
                    format: .number
                        .grouping(.never)
                        .precision(.fractionLength(0...2))
                        .locale(Locale(identifier: "en_US_POSIX"))
                )
                    .keyboardType(.numbersAndPunctuation)

                Picker("Type", selection: directionBinding) {
                    Text("Expense").tag(TransactionDirection.expense)
                    Text("Income").tag(TransactionDirection.income)
                }
                .pickerStyle(.segmented)

                DatePicker("Date", selection: $transaction.date, displayedComponents: [.date, .hourAndMinute])
            }

            Section("Display") {
                Button {
                    isIconPickerPresented = true
                } label: {
                    HStack(spacing: 12) {
                        Text("Icon")
                            .foregroundStyle(.primary)

                        Spacer(minLength: 8)

                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(transaction.iconColor.opacity(0.15))

                            Image(systemName: transaction.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(transaction.iconColor)
                        }
                        .frame(width: 34, height: 34)

                        Text(transaction.icon)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Icon Color")
                        .font(.subheadline.weight(.semibold))

                    HStack(spacing: 10) {
                        ForEach(TransactionColorPreset.presets) { preset in
                            Button {
                                transaction.iconColor = preset.color
                            } label: {
                                Circle()
                                    .fill(preset.color)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white.opacity(0.7), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(preset.name)
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            Section {
                TransactionsFeedRow(
                    item: TransactionFeedItem(
                        card: previewCard,
                        transaction: transaction,
                        date: transaction.date
                    )
                )
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
            } footer: {
                Text("Changes are applied instantly.")
            }
        }
        .navigationTitle("Transaction")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isIconPickerPresented) {
            NavigationStack {
                TransactionIconPickerSheet(selectedIcon: $transaction.icon)
            }
            .presentationDragIndicator(.visible)
        }
    }

    private var directionBinding: Binding<TransactionDirection> {
        Binding(
            get: { transaction.isIncome ? .income : .expense },
            set: { newDirection in
                transaction.isIncome = (newDirection == .income)
            }
        )
    }

    private var previewCard: BankCardMock {
        BankCardMock(
            nickname: "Preview",
            holderName: "ALEX MORGAN",
            last4: "0000",
            fullNumber: "4000000000000000",
            expiry: "01/30",
            cvc: "000",
            brand: "VISA",
            currency: currency,
            balance: 0,
            startColor: Color(red: 0.10, green: 0.24, blue: 0.64),
            endColor: Color(red: 0.20, green: 0.54, blue: 0.95),
            recentTransactions: []
        )
    }
}

private enum TransactionDirection {
    case income
    case expense
}

private struct CardGradientPreset: Identifiable {
    let id: String
    let name: String
    let startColor: Color
    let endColor: Color

    static let presets: [CardGradientPreset] = [
        .init(id: "ocean", name: "Ocean", startColor: Color(red: 0.09, green: 0.24, blue: 0.63), endColor: Color(red: 0.18, green: 0.56, blue: 0.94)),
        .init(id: "emerald", name: "Emerald", startColor: Color(red: 0.05, green: 0.32, blue: 0.23), endColor: Color(red: 0.13, green: 0.71, blue: 0.53)),
        .init(id: "berry", name: "Berry", startColor: Color(red: 0.31, green: 0.13, blue: 0.45), endColor: Color(red: 0.78, green: 0.26, blue: 0.62)),
        .init(id: "sunset", name: "Sunset", startColor: Color(red: 0.70, green: 0.23, blue: 0.17), endColor: Color(red: 0.97, green: 0.58, blue: 0.17)),
        .init(id: "slate", name: "Slate", startColor: Color(red: 0.15, green: 0.18, blue: 0.27), endColor: Color(red: 0.31, green: 0.36, blue: 0.50)),
        .init(id: "ivory", name: "Ivory", startColor: Color(red: 0.94, green: 0.95, blue: 0.97), endColor: Color(red: 0.985, green: 0.985, blue: 0.995))
    ]
}

private struct CardArtworkPreset: Identifiable {
    let id: String
    let name: String
    let assetName: String

    static let customUploadID = "custom-upload"

    static let presets: [CardArtworkPreset] = [
        .init(id: "design-01", name: "Design 01", assetName: "CardDesign01"),
        .init(id: "design-02", name: "Design 02", assetName: "CardDesign02"),
        .init(id: "design-03", name: "Design 03", assetName: "CardDesign03"),
        .init(id: "design-04", name: "Design 04", assetName: "CardDesign04"),
        .init(id: "design-05", name: "Design 05", assetName: "CardDesign05")
    ]
}

private enum CardArtworkPresetImageProcessor {
    private static let cardAspectRatio: CGFloat = 1.586

    static func preparedData(fromAssetNamed assetName: String) -> Data? {
        guard let image = UIImage(named: assetName),
              let cgImage = image.cgImage else {
            return nil
        }

        let trimmed = trimOuterWhiteMatte(from: cgImage) ?? cgImage
        let cropped = cropToCardAspectIfNeeded(trimmed)
        let normalized = UIImage(cgImage: cropped, scale: image.scale, orientation: .up)
        return normalized.pngData()
    }

    private static func trimOuterWhiteMatte(from cgImage: CGImage) -> CGImage? {
        guard let dataProvider = cgImage.dataProvider,
              let data = dataProvider.data,
              let pointer = CFDataGetBytePtr(data) else {
            return nil
        }

        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = max(1, cgImage.bitsPerPixel / 8)
        let bytesPerRow = cgImage.bytesPerRow

        guard bytesPerPixel >= 4 else { return nil }

        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1

        for y in 0..<height {
            let rowOffset = y * bytesPerRow
            for x in 0..<width {
                let offset = rowOffset + (x * bytesPerPixel)
                let red = pointer[offset]
                let green = pointer[offset + 1]
                let blue = pointer[offset + 2]
                let alpha = pointer[offset + 3]

                let isWhiteMattePixel = alpha < 10 || (red > 245 && green > 245 && blue > 245)
                if isWhiteMattePixel { continue }

                minX = min(minX, x)
                minY = min(minY, y)
                maxX = max(maxX, x)
                maxY = max(maxY, y)
            }
        }

        guard maxX >= minX, maxY >= minY else { return nil }

        let cropRect = CGRect(
            x: minX,
            y: minY,
            width: (maxX - minX) + 1,
            height: (maxY - minY) + 1
        ).integral

        return cgImage.cropping(to: cropRect)
    }

    private static func cropToCardAspectIfNeeded(_ cgImage: CGImage) -> CGImage {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        guard height > 0 else { return cgImage }

        let currentAspect = width / height
        if abs(currentAspect - cardAspectRatio) < 0.001 {
            return cgImage
        }

        var cropRect = CGRect(x: 0, y: 0, width: width, height: height)

        if currentAspect > cardAspectRatio {
            let targetWidth = height * cardAspectRatio
            cropRect.origin.x = (width - targetWidth) / 2
            cropRect.size.width = targetWidth
        } else {
            let targetHeight = width / cardAspectRatio
            cropRect.origin.y = (height - targetHeight) / 2
            cropRect.size.height = targetHeight
        }

        return cgImage.cropping(to: cropRect.integral) ?? cgImage
    }
}

private struct TransactionColorPreset: Identifiable {
    let id: String
    let name: String
    let color: Color

    static let presets: [TransactionColorPreset] = [
        .init(id: "blue", name: "Blue", color: .blue),
        .init(id: "green", name: "Green", color: .green),
        .init(id: "orange", name: "Orange", color: .orange),
        .init(id: "red", name: "Red", color: .red),
        .init(id: "brown", name: "Brown", color: .brown),
        .init(id: "indigo", name: "Indigo", color: .indigo),
        .init(id: "teal", name: "Teal", color: .teal),
        .init(id: "gray", name: "Gray", color: .gray),
        .init(id: "mint", name: "Mint", color: .mint)
    ]
}

private struct TransactionIconPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedIcon: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(TransactionIconPreset.icons, id: \.self) { icon in
                    Button {
                        selectedIcon = icon
                        dismiss()
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.secondarySystemGroupedBackground))

                            if selectedIcon == icon {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color.brandAccent, lineWidth: 1.5)
                            }

                            Image(systemName: icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(selectedIcon == icon ? Color.brandAccent : .primary)
                        }
                        .frame(height: 56)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(icon)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Choose Icon")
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

private struct TransactionTemplatePreset: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let amount: Decimal
    let isIncome: Bool
    let icon: String
    let iconColor: Color

    func makeTransaction(date: Date = Date()) -> CardTransaction {
        CardTransaction(
            title: title,
            subtitle: subtitle,
            amount: amount,
            isIncome: isIncome,
            icon: icon,
            iconColor: iconColor,
            date: date
        )
    }

    private static func decimal(_ value: String) -> Decimal {
        Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")) ?? 0
    }

    static let presets: [TransactionTemplatePreset] = [
        .init(id: "coffee", title: "Coffee", subtitle: "Cafe", amount: decimal("6.80"), isIncome: false, icon: "cup.and.saucer.fill", iconColor: .brown),
        .init(id: "groceries", title: "Groceries", subtitle: "Supermarket", amount: decimal("84.30"), isIncome: false, icon: "cart.fill", iconColor: .green),
        .init(id: "restaurant", title: "Restaurant", subtitle: "Dinner", amount: decimal("42.15"), isIncome: false, icon: "fork.knife", iconColor: .orange),
        .init(id: "transport", title: "Transport", subtitle: "City Pass", amount: decimal("18.00"), isIncome: false, icon: "tram.fill", iconColor: .indigo),
        .init(id: "fuel", title: "Fuel", subtitle: "Gas Station", amount: decimal("55.90"), isIncome: false, icon: "fuelpump.fill", iconColor: .orange),
        .init(id: "entertainment", title: "Entertainment", subtitle: "Cinema", amount: decimal("19.99"), isIncome: false, icon: "film.fill", iconColor: .purple),
        .init(id: "streaming", title: "Streaming", subtitle: "Monthly Subscription", amount: decimal("12.99"), isIncome: false, icon: "tv.fill", iconColor: .red),
        .init(id: "topup", title: "Top Up", subtitle: "Cash Deposit", amount: decimal("120.00"), isIncome: true, icon: "arrow.down.circle.fill", iconColor: .blue),
        .init(id: "internet", title: "Internet", subtitle: "Home Provider", amount: decimal("24.00"), isIncome: false, icon: "wifi", iconColor: .teal),
        .init(id: "utilities", title: "Utilities", subtitle: "Electricity", amount: decimal("67.50"), isIncome: false, icon: "bolt.fill", iconColor: .yellow),
        .init(id: "rent", title: "Rent", subtitle: "Monthly Payment", amount: decimal("850.00"), isIncome: false, icon: "house.fill", iconColor: .gray),
        .init(id: "gym", title: "Gym", subtitle: "Fitness Club", amount: decimal("39.00"), isIncome: false, icon: "dumbbell.fill", iconColor: .mint),
        .init(id: "pharmacy", title: "Pharmacy", subtitle: "Health", amount: decimal("22.70"), isIncome: false, icon: "cross.case.fill", iconColor: .pink),
        .init(id: "shopping", title: "Shopping", subtitle: "Retail", amount: decimal("96.40"), isIncome: false, icon: "bag.fill", iconColor: .cyan),
        .init(id: "salary", title: "Salary", subtitle: "Company Payroll", amount: decimal("3200.00"), isIncome: true, icon: "briefcase.fill", iconColor: .green),
        .init(id: "freelance", title: "Freelance", subtitle: "Client Payment", amount: decimal("480.00"), isIncome: true, icon: "banknote.fill", iconColor: .green),
        .init(id: "transferIn", title: "Transfer In", subtitle: "From Another Card", amount: decimal("250.00"), isIncome: true, icon: "arrow.down.circle.fill", iconColor: .blue),
        .init(id: "transferOut", title: "Transfer Out", subtitle: "To Another Card", amount: decimal("150.00"), isIncome: false, icon: "arrow.up.circle.fill", iconColor: .orange),
        .init(id: "cashback", title: "Cashback", subtitle: "Card Reward", amount: decimal("7.25"), isIncome: true, icon: "checkmark.seal.fill", iconColor: .mint),
        .init(id: "travel", title: "Travel", subtitle: "Flight Ticket", amount: decimal("289.00"), isIncome: false, icon: "airplane", iconColor: .blue)
    ]
}

private struct TransactionTemplatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currency: CardCurrency
    let onSelect: (TransactionTemplatePreset) -> Void

    var body: some View {
        List {
            ForEach(TransactionTemplatePreset.presets) { preset in
                Button {
                    onSelect(preset)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(preset.iconColor.opacity(0.16))

                            Image(systemName: preset.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(preset.iconColor)
                        }
                        .frame(width: 38, height: 38)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(preset.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        Text(
                            CurrencyAmountFormatter.formatSigned(
                                amount: preset.amount,
                                isIncome: preset.isIncome,
                                currency: currency
                            )
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(preset.isIncome ? Color.green : Color.primary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("Transaction Templates")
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

private enum TransactionIconPreset {
    static let icons: [String] = [
        "cart.fill", "bag.fill", "cup.and.saucer.fill", "takeoutbag.and.cup.and.straw.fill", "fork.knife",
        "car.fill", "fuelpump.fill", "airplane", "tram.fill", "bicycle",
        "house.fill", "bed.double.fill", "wifi", "bolt.fill", "drop.fill",
        "creditcard.fill", "banknote.fill", "wallet.pass.fill", "building.columns.fill", "chart.line.uptrend.xyaxis",
        "apple.logo", "tv.fill", "gamecontroller.fill", "music.note", "film.fill",
        "heart.fill", "cross.case.fill", "pills.fill", "figure.walk", "dumbbell.fill",
        "gift.fill", "ticket.fill", "book.fill", "graduationcap.fill", "briefcase.fill",
        "person.2.fill", "arrow.down.circle.fill", "arrow.up.circle.fill", "arrow.left.arrow.right", "checkmark.seal.fill"
    ]
}

private enum CardArtworkContrastAnalyzer {
    static func prefersDarkText(for imageData: Data) -> Bool {
        guard let image = UIImage(data: imageData) else { return false }
        return averageLuminance(of: image).map { $0 > 0.72 } ?? false
    }

    private static func averageLuminance(of image: UIImage) -> CGFloat? {
        guard let cgImage = image.cgImage else { return nil }

        var pixel = [UInt8](repeating: 0, count: 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: 1, height: 1))

        let red = CGFloat(pixel[0]) / 255.0
        let green = CGFloat(pixel[1]) / 255.0
        let blue = CGFloat(pixel[2]) / 255.0

        return (0.2126 * red) + (0.7152 * green) + (0.0722 * blue)
    }
}
