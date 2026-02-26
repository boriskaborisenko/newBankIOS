import PhotosUI
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    @EnvironmentObject private var appPreferences: AppPreferences

    @State private var requireBiometricForPayments = true
    @State private var transactionAlerts = true
    @State private var transferAlerts = true
    @State private var securityAlerts = true
    @State private var appIconBadges = true
    @State private var newsAndProductUpdates = false
    @State private var marketingPersonalization = false
    @State private var isProfileEditorPresented = false

    var body: some View {
        List {
            Section {
                Button {
                    isProfileEditorPresented = true
                } label: {
                    SettingsProfileHeader()
                }
                .buttonStyle(.plain)
            }

            Section("Security & Privacy") {
                SettingsToggleRow(
                    icon: "faceid",
                    iconColor: Color.brandAccent,
                    title: "Log In with Face ID",
                    subtitle: "Use biometric authentication to unlock the app",
                    isOn: $appPreferences.loginWithFaceID
                )

                SettingsToggleRow(
                    icon: "checkmark.shield.fill",
                    iconColor: .green,
                    title: "Approve Payments with Face ID",
                    subtitle: "Require biometric confirmation for transfers and payments",
                    isOn: $requireBiometricForPayments
                )

                SettingsToggleRow(
                    icon: "eye.slash.fill",
                    iconColor: .purple,
                    title: "Hide Balances on Home",
                    subtitle: "Blur balances until you tap to reveal",
                    isOn: $appPreferences.hideBalancesOnHome
                )

                SettingsNavigationRow(
                    icon: "desktopcomputer",
                    iconColor: .indigo,
                    title: "Trusted Devices & Sessions",
                    subtitle: "Review active sessions and sign out remotely"
                )

                SettingsToggleRow(
                    icon: "person.crop.circle.badge.exclamationmark",
                    iconColor: .pink,
                    title: "Personalized Marketing",
                    subtitle: "Allow tailored offers and product recommendations",
                    isOn: $marketingPersonalization
                )
            }

            Section("Cards & Payments") {
                NavigationLink {
                    CardControlsView()
                } label: {
                    SettingsRowBase(
                        icon: "creditcard.fill",
                        iconColor: .green,
                        title: "Card Controls",
                        subtitle: "Select a card and edit details, style, and transactions"
                    ) {
                        EmptyView()
                    }
                }

                SettingsNavigationRow(
                    icon: "wallet.pass.fill",
                    iconColor: Color.brandAccent,
                    title: "Wallet & NFC",
                    subtitle: "Apple Wallet and tap-to-pay settings"
                )

                SettingsNavigationRow(
                    icon: "chart.bar.doc.horizontal.fill",
                    iconColor: .orange,
                    title: "Spending Categories",
                    subtitle: "Transaction labels and budgeting categories"
                )
            }

            Section("Notifications") {
                SettingsToggleRow(
                    icon: "bell.badge.fill",
                    iconColor: .red,
                    title: "Transaction Alerts",
                    subtitle: "Charges, card payments, and cash withdrawals",
                    isOn: $transactionAlerts
                )

                SettingsToggleRow(
                    icon: "arrow.left.arrow.right.circle.fill",
                    iconColor: Color.brandAccent,
                    title: "Transfer Alerts",
                    subtitle: "Incoming and outgoing transfers",
                    isOn: $transferAlerts
                )

                SettingsToggleRow(
                    icon: "lock.shield.fill",
                    iconColor: .orange,
                    title: "Security Alerts",
                    subtitle: "Sign-ins, device changes, and risk notifications",
                    isOn: $securityAlerts
                )

                SettingsToggleRow(
                    icon: "app.badge.fill",
                    iconColor: .indigo,
                    title: "App Icon Badges",
                    subtitle: "Show unread counts on the home screen icon",
                    isOn: $appIconBadges
                )

                SettingsToggleRow(
                    icon: "megaphone.fill",
                    iconColor: .teal,
                    title: "News & Product Updates",
                    subtitle: "Feature releases, updates, and announcements",
                    isOn: $newsAndProductUpdates
                )

                NavigationLink {
                    SystemNotificationSettingsView()
                } label: {
                    SettingsRowBase(
                        icon: "iphone.gen3",
                        iconColor: .gray,
                        title: "System Notification Settings",
                        subtitle: "Create notifications quickly from presets"
                    ) {
                        EmptyView()
                    }
                }
            }

            Section("Support") {
                SettingsNavigationRow(
                    icon: "questionmark.circle.fill",
                    iconColor: Color.brandAccent,
                    title: "Help Center",
                    subtitle: "Guides, FAQs, and troubleshooting"
                )

                SettingsNavigationRow(
                    icon: "message.fill",
                    iconColor: .green,
                    title: "Chat Support",
                    subtitle: "Contact support in-app"
                )

                SettingsNavigationRow(
                    icon: "exclamationmark.shield.fill",
                    iconColor: .red,
                    title: "Report Lost or Stolen Card",
                    subtitle: "Quickly secure your cards and get help"
                )
            }

            Section {
                Button(role: .destructive) {
                    // Placeholder action.
                } label: {
                    HStack {
                        Spacer()
                        Text("Sign Out")
                            .font(.body.weight(.semibold))
                        Spacer()
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $isProfileEditorPresented) {
            NavigationStack {
                ProfileEditorSheet()
            }
            .presentationDragIndicator(.visible)
        }
    }
}

private enum AppThemePreference: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system:
            return "System"
        case .light:
            return "Light"
        case .dark:
            return "Dark"
        }
    }
}

@MainActor
private struct SettingsProfileHeader: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    var body: some View {
        HStack(spacing: 14) {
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
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: 54, height: 54)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(appDataStore.profileFullName)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text("Premium Banking")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption)
                    Text("Identity verified")
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(.green)
            }

            Spacer(minLength: 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private var profileImage: UIImage? {
        guard let data = appDataStore.profileAvatarData else { return nil }
        return UIImage(data: data)
    }
}

private struct SettingsNavigationRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String

    var body: some View {
        NavigationLink {
            SettingsPlaceholderDetailView(
                title: title,
                subtitle: subtitle,
                icon: icon,
                accentColor: iconColor
            )
        } label: {
            SettingsRowBase(icon: icon, iconColor: iconColor, title: title, subtitle: subtitle) {
                EmptyView()
            }
        }
    }
}

private struct SettingsToggleRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 12) {
            SettingsRowIcon(icon: icon, color: iconColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color.brandAccent)
        }
        .padding(.vertical, 2)
    }
}

private struct SettingsInfoRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            SettingsRowIcon(icon: icon, color: iconColor)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Spacer(minLength: 8)

            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

private struct SettingsThemeRow: View {
    @Binding var selectedTheme: AppThemePreference

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                SettingsRowIcon(icon: "circle.lefthalf.filled", color: .indigo)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Theme")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Choose how the app looks across light and dark mode")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("Theme", selection: $selectedTheme) {
                ForEach(AppThemePreference.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(.vertical, 4)
    }
}

private struct SettingsRowBase<Trailing: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            SettingsRowIcon(icon: icon, color: iconColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 8)

            trailing()
        }
        .padding(.vertical, 2)
    }
}

private struct SettingsRowIcon: View {
    let icon: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(color.opacity(0.14))

            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(color)
        }
        .frame(width: 32, height: 32)
    }
}

@MainActor
private struct ProfileEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appDataStore: AppDataStore

    @State private var avatarPickerItem: PhotosPickerItem?
    @State private var firstName = ""
    @State private var lastName = ""

    var body: some View {
        Form {
            Section("Profile Photo") {
                HStack(spacing: 14) {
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
                                .font(.title3.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 64, height: 64)
                    .clipShape(Circle())

                    VStack(alignment: .leading, spacing: 8) {
                        PhotosPicker(selection: $avatarPickerItem, matching: .images) {
                            Label("Change Photo", systemImage: "photo")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.brandAccent)
                        }
                        .buttonStyle(.plain)

                        if appDataStore.profileAvatarData != nil {
                            Button("Remove Photo", role: .destructive) {
                                appDataStore.profileAvatarData = nil
                            }
                            .font(.caption.weight(.semibold))
                        }
                    }

                    Spacer(minLength: 8)
                }
                .padding(.vertical, 2)
            }

            Section("Name") {
                TextField("First Name", text: $firstName)
                    .textInputAutocapitalization(.words)
                TextField("Last Name", text: $lastName)
                    .textInputAutocapitalization(.words)
            }

            Section {
                Button {
                    appDataStore.profileFirstName = firstName.trimmingCharacters(in: .whitespacesAndNewlines)
                    appDataStore.profileLastName = lastName.trimmingCharacters(in: .whitespacesAndNewlines)
                    dismiss()
                } label: {
                    Text("Save")
                        .frame(maxWidth: .infinity)
                }
                .disabled(firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                          lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
        .onAppear {
            firstName = appDataStore.profileFirstName
            lastName = appDataStore.profileLastName
        }
        .task(id: avatarPickerItem) {
            guard let avatarPickerItem else { return }
            if let data = try? await avatarPickerItem.loadTransferable(type: Data.self) {
                appDataStore.profileAvatarData = data
            }
        }
    }

    private var profileImage: UIImage? {
        guard let data = appDataStore.profileAvatarData else { return nil }
        return UIImage(data: data)
    }
}

private struct SettingsPlaceholderDetailView: View {
    let title: String
    let subtitle: String
    let icon: String
    let accentColor: Color

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(accentColor.opacity(0.15))

                Image(systemName: icon)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(accentColor)
            }
            .frame(width: 88, height: 88)

            Text(title)
                .font(.title2.weight(.semibold))

            Text(subtitle)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)

            Spacer()
        }
        .padding(.top, 48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SystemNotificationSettingsView: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    @State private var selectedPreset: NotificationPreset = .paymentApproved
    @State private var category: String = ""
    @State private var title: String = ""
    @State private var message: String = ""
    @State private var badge: String = ""
    @State private var isUnread: Bool = true
    @State private var statusMessage: String?

    var body: some View {
        Form {
            Section("Preset Templates") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(NotificationPreset.allCases) { preset in
                            Button {
                                selectedPreset = preset
                                applyPreset(preset)
                            } label: {
                                Text(preset.shortTitle)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(selectedPreset == preset ? Color.black : Color.primary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(
                                                selectedPreset == preset
                                                ? Color(red: 0.94, green: 0.94, blue: 0.95)
                                                : Color(.secondarySystemGroupedBackground)
                                            )
                                    )
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .strokeBorder(
                                                selectedPreset == preset ? Color.white.opacity(0.96) : Color.white.opacity(0.08),
                                                lineWidth: 1
                                            )
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Text(selectedPreset.helperText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Notification") {
                TextField("Category", text: $category)
                    .textInputAutocapitalization(.words)
                TextField("Title", text: $title)
                    .textInputAutocapitalization(.sentences)

                TextEditor(text: $message)
                    .frame(minHeight: 82)

                TextField("Badge Text", text: $badge)
                    .textInputAutocapitalization(.words)

                Toggle("Mark as unread", isOn: $isUnread)
                    .tint(Color.brandAccent)
            }

            Section {
                Button {
                    addNotification()
                } label: {
                    HStack {
                        Spacer()
                        Text("Add Notification")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                    }
                }
                .disabled(isAddDisabled)

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("System Notification Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            applyPreset(selectedPreset)
        }
    }

    private var isAddDisabled: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func applyPreset(_ preset: NotificationPreset) {
        category = preset.category
        title = preset.title
        message = preset.message
        badge = preset.badge
        isUnread = true
        statusMessage = nil
    }

    private func addNotification() {
        let trimmedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedBadge = badge.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedCategory.isEmpty, !trimmedTitle.isEmpty, !trimmedMessage.isEmpty else { return }

        let notification = BankNotification(
            category: trimmedCategory,
            title: trimmedTitle,
            message: trimmedMessage,
            date: Date(),
            isUnread: isUnread,
            symbol: selectedPreset.symbol,
            accentColor: selectedPreset.accentColor,
            heroStart: selectedPreset.heroStart,
            heroEnd: selectedPreset.heroEnd,
            imageBadgeText: trimmedBadge.isEmpty ? selectedPreset.badge : trimmedBadge
        )

        appDataStore.addNotification(notification)
        statusMessage = "Notification added."
    }
}

private enum NotificationPreset: String, CaseIterable, Identifiable {
    case paymentApproved
    case incomingTransfer
    case securityAlert
    case wallet
    case cashback
    case statement
    case exchangeRate
    case cardFrozen
    case subscription
    case travel

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .paymentApproved: return "Payment"
        case .incomingTransfer: return "Transfer"
        case .securityAlert: return "Security"
        case .wallet: return "Wallet"
        case .cashback: return "Cashback"
        case .statement: return "Statement"
        case .exchangeRate: return "FX Rate"
        case .cardFrozen: return "Card Frozen"
        case .subscription: return "Subscription"
        case .travel: return "Travel"
        }
    }

    var helperText: String {
        switch self {
        case .paymentApproved:
            return "Card payment confirmation"
        case .incomingTransfer:
            return "Incoming funds update"
        case .securityAlert:
            return "Suspicious sign-in notice"
        case .wallet:
            return "Wallet/NFC status update"
        case .cashback:
            return "Rewards and cashback credit"
        case .statement:
            return "Monthly statement reminder"
        case .exchangeRate:
            return "Exchange-rate movement"
        case .cardFrozen:
            return "Card security state changed"
        case .subscription:
            return "Recurring payment was charged"
        case .travel:
            return "Travel spend and location insight"
        }
    }

    var category: String {
        switch self {
        case .paymentApproved: return "Card Activity"
        case .incomingTransfer: return "Transfer"
        case .securityAlert: return "Security"
        case .wallet: return "Wallet"
        case .cashback: return "Rewards"
        case .statement: return "Reminder"
        case .exchangeRate: return "Market"
        case .cardFrozen: return "Security"
        case .subscription: return "Card Activity"
        case .travel: return "Travel"
        }
    }

    var title: String {
        switch self {
        case .paymentApproved: return "Payment Approved"
        case .incomingTransfer: return "Incoming Transfer"
        case .securityAlert: return "New Device Sign-In"
        case .wallet: return "Card Added to Wallet"
        case .cashback: return "Cashback Posted"
        case .statement: return "Statement Ready"
        case .exchangeRate: return "Rate Alert: EUR/USD"
        case .cardFrozen: return "Card Frozen"
        case .subscription: return "Subscription Charged"
        case .travel: return "Travel Spend Alert"
        }
    }

    var message: String {
        switch self {
        case .paymentApproved:
            return "Your card •••• 2741 was charged $74.10 at Whole Foods."
        case .incomingTransfer:
            return "You received $500.00 from Main Account to Savings Card."
        case .securityAlert:
            return "A new sign-in to your account was detected from San Francisco, CA."
        case .wallet:
            return "Travel Credit •••• 8824 was added to Apple Wallet successfully."
        case .cashback:
            return "$12.45 cashback was added to your Main Debit card rewards balance."
        case .statement:
            return "Your monthly statement is ready for review and download."
        case .exchangeRate:
            return "EUR moved by +1.4% today. You can exchange at a favorable rate now."
        case .cardFrozen:
            return "Your card •••• 2741 is now frozen. You can unfreeze it anytime."
        case .subscription:
            return "Netflix charged $15.99 from your Main Debit card."
        case .travel:
            return "You spent €58.40 in Milan. Tap for location and merchant details."
        }
    }

    var badge: String {
        switch self {
        case .paymentApproved: return "Groceries"
        case .incomingTransfer: return "Income"
        case .securityAlert: return "Secure"
        case .wallet: return "Wallet"
        case .cashback: return "Rewards"
        case .statement: return "Statement"
        case .exchangeRate: return "FX"
        case .cardFrozen: return "Protection"
        case .subscription: return "Subscription"
        case .travel: return "Travel"
        }
    }

    var symbol: String {
        switch self {
        case .paymentApproved: return "cart.fill"
        case .incomingTransfer: return "arrow.down.left.circle.fill"
        case .securityAlert: return "lock.shield.fill"
        case .wallet: return "wallet.pass.fill"
        case .cashback: return "sparkles"
        case .statement: return "doc.text.fill"
        case .exchangeRate: return "chart.line.uptrend.xyaxis"
        case .cardFrozen: return "snowflake"
        case .subscription: return "repeat.circle.fill"
        case .travel: return "airplane"
        }
    }

    var accentColor: Color {
        switch self {
        case .paymentApproved: return .orange
        case .incomingTransfer: return .green
        case .securityAlert: return Color.brandAccent
        case .wallet: return .indigo
        case .cashback: return .pink
        case .statement: return .teal
        case .exchangeRate: return .blue
        case .cardFrozen: return .red
        case .subscription: return .purple
        case .travel: return .mint
        }
    }

    var heroStart: Color {
        switch self {
        case .paymentApproved: return Color(red: 0.98, green: 0.56, blue: 0.16)
        case .incomingTransfer: return Color(red: 0.10, green: 0.58, blue: 0.38)
        case .securityAlert: return Color(red: 0.86, green: 0.20, blue: 0.28)
        case .wallet: return Color(red: 0.31, green: 0.31, blue: 0.80)
        case .cashback: return Color(red: 0.90, green: 0.34, blue: 0.62)
        case .statement: return Color(red: 0.12, green: 0.57, blue: 0.62)
        case .exchangeRate: return Color(red: 0.10, green: 0.39, blue: 0.79)
        case .cardFrozen: return Color(red: 0.77, green: 0.16, blue: 0.24)
        case .subscription: return Color(red: 0.41, green: 0.22, blue: 0.69)
        case .travel: return Color(red: 0.11, green: 0.64, blue: 0.53)
        }
    }

    var heroEnd: Color {
        switch self {
        case .paymentApproved: return Color(red: 0.95, green: 0.32, blue: 0.22)
        case .incomingTransfer: return Color(red: 0.16, green: 0.78, blue: 0.58)
        case .securityAlert: return Color(red: 0.98, green: 0.43, blue: 0.46)
        case .wallet: return Color(red: 0.55, green: 0.45, blue: 0.95)
        case .cashback: return Color(red: 0.98, green: 0.58, blue: 0.64)
        case .statement: return Color(red: 0.22, green: 0.79, blue: 0.78)
        case .exchangeRate: return Color(red: 0.20, green: 0.57, blue: 0.92)
        case .cardFrozen: return Color(red: 0.95, green: 0.32, blue: 0.36)
        case .subscription: return Color(red: 0.67, green: 0.36, blue: 0.89)
        case .travel: return Color(red: 0.24, green: 0.81, blue: 0.70)
        }
    }
}
