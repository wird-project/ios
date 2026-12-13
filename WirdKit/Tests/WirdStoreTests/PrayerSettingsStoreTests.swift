import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct PrayerSettingsStoreTests {
    @Test func aFirstLaunchStartsOnTheNeutralPrayerSettings() throws {
        let (store, context) = try freshStore()
        #expect(store.prayer.parameters == .neutral)
        #expect(try count(of: AppSettings.self, in: context) == 0, "reading the settings wrote a row")
    }

    @Test func ofTwoRowsTheLastChangedHolds() throws {
        let (store, context) = try freshStore()
        let older = AppSettings()
        older.prayerParameters = PrayerParameters(
            method: .ummAlQura, madhhab: .hanafi, highLatitudeRule: nil, customAngles: .muslimWorldLeague
        )
        older.updatedAt = .now - 60
        let newer = AppSettings()
        newer.prayerParameters = .neutral
        [newer, older].forEach(context.insert)

        store.database.save()

        #expect(store.prayer.parameters == .neutral)
    }

    @Test func chosenPrayerSettingsSurviveTheNextReadInOneRow() throws {
        let (store, context) = try freshStore()
        let chosen = PrayerParameters(
            method: .custom, madhhab: .hanafi, highLatitudeRule: .seventhOfTheNight,
            customAngles: TwilightAngles(fajr: 19.5, isha: 17.5)
        )

        store.prayer.set(chosen)

        let reopened = stores(over: context)
        #expect(reopened.prayer.parameters == chosen)
        #expect(try count(of: AppSettings.self, in: context) == 1)
    }
}
