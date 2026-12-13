import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdData
import WirdDomain

@MainActor
struct PrayerTimesSettingsTests {
    @Test func everyCalculationMethodHasItsName() {
        #expect(CalculationMethodID.allCases.allSatisfy { PrayerTimesSettings.methods[$0] != nil })
    }

    @Test(arguments: [
        ("12", 12, false), ("12,5", 12.5, false), ("\u{0661}\u{0668}", 18, false), ("8", 8, false), ("25", 25, false),
        ("1", 17, true), ("180", 17, true), ("25.1", 17, true), ("", 17, false), (".", 17, false),
    ])
    func anAngleTypedCountsWhereItCanBeChosenAndElseTheLastStays(typed: String, angle: Double, isOutside: Bool) {
        let settled = AngleRow.settled(typed, last: 17)

        #expect(settled.angle == angle)
        #expect(settled.isOutside == isOutside, "\(typed)")
    }

    /// Whole at every size of text, on the narrowest phone and with the widest times.
    @Test(arguments: DynamicTypeSize.allCases)
    func todaysTimesAreNeverCut(size: DynamicTypeSize) throws {
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let day = try #require(AdhanPrayerTimes().prayerDay(
            on: Date(timeIntervalSince1970: 1_765_600_000), at: Coordinate(latitude: 21.42, longitude: 39.83),
            using: .neutral, in: zone
        ))
        let times = TodaysTimes(day: day)
            .environment(\.locale, Locale(identifier: "en_US"))
            .dynamicTypeSize(size)
        let width: CGFloat = 375 - 4 * 16
        let fitted = UIHostingController(rootView: times).sizeThatFits(in: CGSize(width: width, height: 4000))

        #expect(fitted.width <= width + 0.5)
    }
}
