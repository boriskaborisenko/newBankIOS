import SwiftUI

struct NotificationsView: View {
    @EnvironmentObject private var appDataStore: AppDataStore

    var body: some View {
        List {
            ForEach(appDataStore.notifications) { notification in
                NavigationLink {
                    NotificationDetailView(notificationID: notification.id)
                } label: {
                    NotificationListCard(notification: notification)
                }
                .buttonStyle(.plain)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        appDataStore.removeNotification(notification.id)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .overlay {
            if appDataStore.notifications.isEmpty {
                ContentUnavailableView(
                    "No Notifications",
                    systemImage: "bell.slash",
                    description: Text("Added notifications will appear here.")
                )
            }
        }
    }
}

private struct NotificationListCard: View {
    let notification: BankNotification

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            NotificationThumbnail(notification: notification)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(notification.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Spacer(minLength: 6)

                    Text(NotificationsDate.formatListTime(notification.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(notification.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    Text(notification.category)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(notification.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(notification.accentColor.opacity(0.12))
                        )

                    if notification.isUnread {
                        Circle()
                            .fill(Color.brandAccent)
                            .frame(width: 7, height: 7)

                        Text("New")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct NotificationThumbnail: View {
    let notification: BankNotification

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [notification.heroStart, notification.heroEnd],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(.white.opacity(0.18))
                .frame(width: 28, height: 28)
                .offset(x: 12, y: -12)

            Image(systemName: notification.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 54, height: 54)
    }
}

private struct NotificationDetailView: View {
    @EnvironmentObject private var appDataStore: AppDataStore
    let notificationID: UUID

    private var notification: BankNotification? {
        appDataStore.notifications.first(where: { $0.id == notificationID })
    }

    var body: some View {
        Group {
            if let notification {
                ScrollView {
                    VStack(spacing: 16) {
                        VStack(spacing: 0) {
                            NotificationHeroCard(notification: notification)

                            VStack(alignment: .leading, spacing: 12) {
                                HStack(spacing: 8) {
                                    Text(notification.category)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(notification.accentColor)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(notification.accentColor.opacity(0.12))
                                        )

                                    Spacer()

                                    Text(NotificationsDate.formatDetailDate(notification.date))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Text(notification.title)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.primary)

                                Text(notification.message)
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)

                                Divider()

                                VStack(alignment: .leading, spacing: 8) {
                                    Label("This is a notification detail card preview.", systemImage: "info.circle.fill")
                                    Label("We can later add actions, status, and deep links here.", systemImage: "arrowshape.turn.up.right.fill")
                                }
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .background(Color(.secondarySystemGroupedBackground))
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color.white.opacity(0.03), lineWidth: 1)
                        }
                        .shadow(color: .black.opacity(0.10), radius: 14, x: 0, y: 8)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
                }
                .background(Color(.systemGroupedBackground))
                .onAppear {
                    appDataStore.markNotificationAsRead(notificationID)
                }
            } else {
                ContentUnavailableView(
                    "Notification Not Found",
                    systemImage: "bell.slash",
                    description: Text("This notification may have been removed.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(.systemGroupedBackground))
            }
        }
        .navigationTitle("Notification")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct NotificationHeroCard: View {
    let notification: BankNotification

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [notification.heroStart, notification.heroEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white.opacity(0.16))
                            .frame(width: 54, height: 54)

                        Image(systemName: notification.symbol)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(notification.imageBadgeText)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(notification.category)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                }

                Spacer(minLength: 0)

                Text(notification.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)

                Text(NotificationsDate.formatDetailDate(notification.date))
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.86))
            }
            .padding(16)
        }
        .frame(height: 220)
    }
}

private enum NotificationsDate {
    static func formatListTime(_ date: Date) -> String {
        if Calendar.current.isDateInToday(date) {
            return listTimeFormatter.string(from: date)
        }
        return listDateFormatter.string(from: date)
    }

    static func formatDetailDate(_ date: Date) -> String {
        detailFormatter.string(from: date)
    }

    private static let listTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "h:mm a"
        return formatter
    }()

    private static let listDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    private static let detailFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()
}
