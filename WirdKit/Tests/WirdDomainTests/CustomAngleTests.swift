import Foundation
import Testing
@testable import WirdDomain

@Suite("Custom twilight angles")
struct CustomAngleTests {
    private let hamburg = Coordinate(latitude: 53.5511, longitude: 9.9937)
    private let zone = TimeZone(identifier: "Europe/Berlin")!
    private let engine = AdhanPrayerTimes()

    private var august19: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar.date(from: DateComponents(year: 2026, month: 8, day: 19, hour: 12))!
    }

    private func clock(_ instant: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: instant)
    }

    private func parameters(fajr: Double, isha: Double) -> PrayerParameters {
        PrayerParameters(
            method: .custom,
            madhhab: .standard,
            highLatitudeRule: .middleOfTheNight,
            customAngles: TwilightAngles(fajr: fajr, isha: isha)
        )
    }

    @Test func aReadersOwnAnglesReachAMasjidNoShippedMethodDoes() throws {
        let times = try #require(engine.prayerDay(
            on: august19, at: hamburg, using: parameters(fajr: 14, isha: 13.5), in: zone
        ))
        #expect(clock(times.fajr) == "04:18")
        #expect(clock(times.isha) == "22:23")
    }

    @Test func theOverrideReachesTheComputationRatherThanLeavingOtherAtZero() throws {
        let times = try #require(engine.prayerDay(
            on: august19, at: hamburg, using: parameters(fajr: 18, isha: 17), in: zone
        ))
        #expect(clock(times.fajr) != clock(times.sunrise))
        let league = PrayerParameters(
            method: .muslimWorldLeague, madhhab: .standard, highLatitudeRule: .middleOfTheNight
        )
        let leagueTimes = try #require(engine.prayerDay(
            on: august19, at: hamburg, using: league, in: zone
        ))
        #expect(times.fajr == leagueTimes.fajr)
        #expect(times.isha == leagueTimes.isha)
    }

    @Test func anAngleOutsideTheRangeIsClampedRatherThanComputed() {
        #expect(TwilightAngles(fajr: 0, isha: 90).fajr == TwilightAngles.range.lowerBound)
        #expect(TwilightAngles(fajr: 0, isha: 90).isha == TwilightAngles.range.upperBound)
    }

    @Test func inSummerTheAngleIsUnreachableAndTheRuleIsLoadBearing() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let june21 = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 12)))
        let league = PrayerParameters(
            method: .muslimWorldLeague, madhhab: .standard, highLatitudeRule: .middleOfTheNight
        )
        let times = try #require(engine.prayerDay(on: june21, at: hamburg, using: league, in: zone))

        let night = times.sunrise.addingTimeInterval(86400).timeIntervalSince(times.maghrib)
        let floor = times.sunrise.addingTimeInterval(-night / 2)
        #expect(abs(times.fajr.timeIntervalSince(floor)) < 90)
    }
}
