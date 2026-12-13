import UserNotifications

/// A reminder the reader touched, or pressed «Mark as Read» on.
struct ReminderArrival: Equatable {
    let entryID: UUID
    let windowStart: Date
    /// Whether the reader is to be asked where the reading goes on from, before its share is marked read.
    let marks: Bool
    /// Tells two touches apart, on two reminders of one opening.
    private let touch = UUID()

    init(_ reminder: ReminderKey, marks: Bool) {
        entryID = reminder.entryID
        windowStart = reminder.windowStart
        self.marks = marks
    }
}

final class ReminderDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let category = "reminder"
    /// Of a reminder whose «Mark as Read» opens the app on a question. The reminder held open knows both by name.
    static let askingCategory = "reminder.asks"
    private static let markAsRead = "markAsRead"

    private let opened: (ReminderKey) -> Void
    private let marked: (ReminderKey) async -> Void

    init(opened: @escaping (ReminderKey) -> Void, marked: @escaping (ReminderKey) async -> Void) {
        self.opened = opened
        self.marked = marked
        super.init()
        UNUserNotificationCenter.current().setNotificationCategories([
            Self.make(Self.category, marking: []),
            Self.make(Self.askingCategory, marking: .foreground),
        ])
    }

    private static func make(
        _ identifier: String, marking options: UNNotificationActionOptions
    ) -> UNNotificationCategory {
        let mark = UNNotificationAction(
            identifier: markAsRead, title: String(localized: "Mark as Read"), options: options,
            icon: UNNotificationActionIcon(systemImageName: "checkmark.circle")
        )
        return UNNotificationCategory(
            identifier: identifier, actions: [mark], intentIdentifiers: [],
            hiddenPreviewsBodyPlaceholder: String(localized: "reminder.hidden", defaultValue: "Reminder")
        )
    }

    nonisolated func userNotificationCenter(
        _: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        Self.options(for: notification.request)
    }

    /// iPhone wants its completion on the main thread, which the `async` form does not keep to.
    nonisolated func userNotificationCenter(
        _: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        let (action, identifier) = (response.actionIdentifier, response.notification.request.identifier)
        Task { @MainActor in
            await answer(action, to: identifier)
            completionHandler()
        }
    }

    private func answer(_ action: String, to identifier: String) async {
        guard let reminder = ReminderKey(identifier: identifier) else { return }
        switch action {
        case UNNotificationDefaultActionIdentifier: opened(reminder)
        case Self.markAsRead: await marked(reminder)
        default: break
        }
    }

    nonisolated static func options(for request: UNNotificationRequest) -> UNNotificationPresentationOptions {
        request.content.interruptionLevel == .passive ? [.list] : [.banner, .list, .sound]
    }
}
