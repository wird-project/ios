import SwiftUI
import UserNotifications
import WirdStore

/// Where the app starts. Unit tests run inside it, over an empty screen: what they make is all there is.
@main
enum Main {
    static func main() {
        #if DEBUG
            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
                return EmptyApp.main()
            }
        #endif
        WirdApp.main()
    }
}

#if DEBUG
    private struct EmptyApp: App {
        var body: some Scene {
            WindowGroup { Color.clear }
        }
    }
#endif

struct WirdApp: App {
    @State private var launch: AppLaunch
    /// `UNUserNotificationCenter` holds its delegate weakly, so the app is what keeps this one alive.
    private let reminderDelegate: ReminderDelegate

    init() {
        let launch = AppLaunch()
        BackgroundRefresh.register { await launch.models?.reminders.rebuildNow() }

        let delegate = ReminderDelegate {
            launch.models?.reminders.arriving = ReminderArrival($0, marks: false)
        } marked: {
            await launch.models?.reminders.markAsRead($0)
        }
        UNUserNotificationCenter.current().delegate = delegate
        reminderDelegate = delegate
        _launch = State(initialValue: launch)
    }

    var body: some Scene {
        WindowGroup {
            if let models = launch.models {
                RootView()
                #if DEBUG || TESTFLIGHT
                    .debugSheet()
                #endif
                    .modifier(AppLife(settings: models.settings))
                    .saysWhatFailed(in: models)
                    .models(models)
            } else {
                UnreadView(tryAgain: launch.open)
            }
        }
    }
}
