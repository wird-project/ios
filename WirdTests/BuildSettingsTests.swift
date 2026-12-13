import Foundation
import Testing
@testable import Wird

/// What `Config/` gives to the property lists and what the code reads are one.
struct BuildSettingsTests {
    /// iOS refuses an identifier the list does not permit, and only a log line says so.
    @Test func iOSPermitsTheRefreshTheAppAsksFor() {
        let permitted = Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]
        #expect(permitted == [BackgroundRefresh.identifier])
    }

    @Test func theNotificationReadsTheGroupTheAppWritesTo() throws {
        let group = try #require(Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String)
        #expect(group == "group." + Bundle.appIdentifier)
        let plugIns = try #require(Bundle.main.builtInPlugInsURL)
        let notification = try #require(Bundle(url: plugIns.appending(path: "WirdNotification.appex")))
        #expect(notification.object(forInfoDictionaryKey: "AppGroup") as? String == group)
    }
}
