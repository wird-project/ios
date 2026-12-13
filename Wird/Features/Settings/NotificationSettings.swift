import SwiftUI
import WirdDomain
import WirdStore

/// Whether reminders can sound, which Programs remind, and until when they are set.
struct NotificationSettings: View {
    @Environment(Reminders.self) private var reminders
    @Environment(MyWirdStore.self) private var myWird
    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale

    private var isNotifying: Bool { reminders.permission.state != .denied }

    var body: some View {
        let reminding = myWird.programs.byReminder(on: .now, in: times.context)
        let notificationSettings = GoesOut(
            title: "Open iPhone Settings", url: UIApplication.openNotificationSettingsURLString
        )
        if !isNotifying {
            Section {
                notificationSettings
            } header: {
                SettingsHeading(title: "Notifications")
            } footer: {
                Text("Notifications for Wird are off in iPhone Settings, so no reminder can sound.")
            }
        }
        if !reminding.isEmpty || isNotifying {
            Section {
                ForEach(reminding.prefix(8)) { ReminderRow(entry: $0) }
                if reminding.count > 8 {
                    AllRemindersRow()
                }
                if isNotifying {
                    notificationSettings
                }
            } header: {
                if isNotifying {
                    SettingsHeading(title: "Notifications")
                }
            } footer: {
                if reminding.isEmpty {
                    Text("Nothing in My Wird reminds you. To turn a reminder on, open a Program’s Time and Reminder.")
                } else if isNotifying, let horizon = reminders.horizon {
                    Text(
                        """
                        Reminders are set until \
                        \(horizon.formatted(.dateTime.day().month(.wide).locale(locale))). Open Wird before then \
                        to keep them coming.
                        """
                    )
                } else {
                    Text("Open Wird from time to time to keep your reminders coming.")
                }
            }
        }
    }
}
