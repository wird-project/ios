import Foundation
import Testing
@testable import WirdDomain

struct PrayerTimesTests {
    private let calculator = AdhanPrayerTimes()

    private let raleigh = Coordinate(latitude: 35.7750, longitude: -78.6336)
    private let oslo = Coordinate(latitude: 59.9094, longitude: 10.7349)
    private let makkah = Coordinate(latitude: 21.4225, longitude: 39.8262)

    private let newYork = TimeZone(identifier: "America/New_York")!
    private let osloZone = TimeZone(identifier: "Europe/Oslo")!
    private let riyadh = TimeZone(identifier: "Asia/Riyadh")!

    @Test func raleighUnderTheHanafiAsr() throws {
        let day = try #require(calculator.prayerDay(
            on: noon(2015, 7, 12, newYork),
            at: raleigh,
            using: PrayerParameters(method: .northAmerica, madhhab: .hanafi, highLatitudeRule: nil),
            in: newYork
        ))

        #expect(clock(day.fajr, newYork) == "4:42 AM")
        #expect(clock(day.sunrise, newYork) == "6:08 AM")
        #expect(clock(day.dhuhr, newYork) == "1:21 PM")
        #expect(clock(day.asr, newYork) == "6:22 PM")
        #expect(clock(day.maghrib, newYork) == "8:32 PM")
        #expect(clock(day.isha, newYork) == "9:57 PM")
    }

    @Test func raleighUnderTheStandardAsr() throws {
        let day = try #require(calculator.prayerDay(
            on: noon(2015, 12, 1, newYork),
            at: raleigh,
            using: .neutral,
            in: newYork
        ))

        #expect(clock(day.fajr, newYork) == "5:35 AM")
        #expect(clock(day.sunrise, newYork) == "7:06 AM")
        #expect(clock(day.dhuhr, newYork) == "12:05 PM")
        #expect(clock(day.asr, newYork) == "2:42 PM")
        #expect(clock(day.maghrib, newYork) == "5:01 PM")
        #expect(clock(day.isha, newYork) == "6:26 PM")
    }

    @Test func theNightAnchorsCrossMidnight() throws {
        let parameters = PrayerParameters(
            method: .muslimWorldLeague,
            madhhab: .standard,
            highLatitudeRule: .middleOfTheNight
        )
        let day = try #require(calculator.prayerDay(
            on: noon(2016, 7, 1, osloZone), at: oslo, using: parameters, in: osloZone
        ))

        #expect(dayAndClock(day.maghrib, osloZone) == "7/1/16, 10:41 PM")
        #expect(dayAndClock(day.middleOfNight, osloZone) == "7/2/16, 12:01 AM")
        #expect(dayAndClock(day.lastThirdOfNight, osloZone) == "7/2/16, 12:27 AM")
    }

    @Test(arguments: [
        (Coordinate(latitude: 35.7750, longitude: -78.6336), "America/New_York"),
        (Coordinate(latitude: 59.9094, longitude: 10.7349), "Europe/Oslo"),
        (Coordinate(latitude: 21.4225, longitude: 39.8262), "Asia/Riyadh"),
    ])
    func nightRunsFromMaghribToTheNextFajr(coordinate: Coordinate, zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let today = try #require(calculator.prayerDay(
            on: noon(2026, 3, 14, zone), at: coordinate, using: .neutral, in: zone
        ))
        let tomorrow = try #require(calculator.prayerDay(
            on: noon(2026, 3, 15, zone), at: coordinate, using: .neutral, in: zone
        ))

        #expect(today.maghrib < today.middleOfNight)
        #expect(today.middleOfNight < today.lastThirdOfNight)
        #expect(today.lastThirdOfNight < tomorrow.fajr)
    }

    @Test func theHighLatitudeRuleFollowsTheLatitudeUntilTheReaderChooses() {
        #expect(calculator.highLatitudeRuleInForce(for: .neutral, at: raleigh) == .middleOfTheNight)
        #expect(calculator.highLatitudeRuleInForce(for: .neutral, at: oslo) == .seventhOfTheNight)

        var chosen = PrayerParameters.neutral
        chosen.highLatitudeRule = .twilightAngle
        #expect(calculator.highLatitudeRuleInForce(for: chosen, at: oslo) == .twilightAngle)
        #expect(calculator.highLatitudeRuleInForce(for: chosen, at: raleigh) == .twilightAngle)
    }

    @Test func theNeutralDefaultIsMuslimWorldLeagueAndNothingElse() {
        #expect(PrayerParameters.neutral.method == .muslimWorldLeague)
        #expect(PrayerParameters.neutral.madhhab == .standard)
        #expect(PrayerParameters.neutral.highLatitudeRule == nil)
    }

    @Test func ummAlQuraIshaIsNinetyMinutesAfterMaghribInRamadanToo() throws {
        let hijri = HijriCalendar.calendar(in: riyadh)
        let parameters = PrayerParameters(method: .ummAlQura, madhhab: .standard, highLatitudeRule: nil)

        let inRamadan = noon(2026, 3, 1, riyadh)
        let outsideRamadan = noon(2026, 6, 1, riyadh)
        #expect(hijri.component(.month, from: inRamadan) == 9)
        #expect(hijri.component(.month, from: outsideRamadan) != 9)

        for instant in [inRamadan, outsideRamadan] {
            let day = try #require(calculator.prayerDay(
                on: instant, at: makkah, using: parameters, in: riyadh
            ))
            #expect(day.isha.timeIntervalSince(day.maghrib) == 90 * 60)
        }
    }

    /// Where the sun does not set or does not rise, the Fiqh Council takes the times of latitude 45°.
    @Test(arguments: [
        (6, Coordinate(latitude: 69.6492, longitude: 18.9553), 45.0),
        (12, Coordinate(latitude: 69.6492, longitude: 18.9553), 45.0),
        (12, Coordinate(latitude: -70, longitude: 11.6), -45.0),
    ])
    func withoutASunriseOrASunsetTheTimesAreThoseOf45(month: Int, place: Coordinate, latitude: Double) throws {
        let date = noon(2026, month, 21, osloZone)
        let at45 = Coordinate(latitude: latitude, longitude: place.longitude)
        let day = try #require(calculator.prayerDay(on: date, at: place, using: .neutral, in: osloZone))
        let there = try #require(calculator.prayerDay(on: date, at: at45, using: .neutral, in: osloZone))

        #expect(day.isOfLatitude45 && !there.isOfLatitude45)
        #expect(PrayerAnchor.allCases.allSatisfy { day[$0] == there[$0] })
    }

    @Test(arguments: [AsrMadhhab.standard, .hanafi])
    func aYearInTheFarNorthHasItsTimesInOrderEveryDay(madhhab: AsrMadhhab) throws {
        let tromso = Coordinate(latitude: 69.6492, longitude: 18.9553)
        let parameters = PrayerParameters(method: .muslimWorldLeague, madhhab: madhhab, highLatitudeRule: nil)
        let days = try (0 ... 365).map { offset in
            try #require(calculator.prayerDay(
                on: noon(2026, 1, 1 + offset, osloZone), at: tromso, using: parameters, in: osloZone
            ))
        }
        for (day, next) in zip(days, days.dropFirst()) {
            let times = [
                day.fajr, day.sunrise, day.dhuhr, day.asr, day.maghrib, day.middleOfNight, day.lastThirdOfNight,
                next.fajr,
            ]
            #expect(times == times.sorted(), "\(dayAndClock(day.dhuhr, osloZone))")
            #expect(day.maghrib < day.isha && day.isha < next.sunrise, "\(dayAndClock(day.dhuhr, osloZone))")
        }
        #expect(days.count { !$0.isOfLatitude45 } == 239)
    }

    /// Wird's own Asr, from latitude 65° on, against the library's just below it, where that is still right.
    @Test(arguments: [AsrMadhhab.standard, .hanafi], [CalculationMethodID.muslimWorldLeague, .dubai, .turkey])
    func asrIsTheLibrarysWhereTheSunIsHighEnough(madhhab: AsrMadhhab, method: CalculationMethodID) throws {
        let parameters = PrayerParameters(method: method, madhhab: madhhab, highLatitudeRule: nil)
        for month in 3 ... 9 {
            let days = try [64.999, 65].map { latitude in
                try #require(calculator.prayerDay(
                    on: noon(2026, month, 15, osloZone), at: Coordinate(latitude: latitude, longitude: 18.9553),
                    using: parameters, in: osloZone
                ))
            }
            #expect(abs(days[0].asr.timeIntervalSince(days[1].asr)) <= 120, "\(month)")
        }
    }

    /// The last night before the midnight sun ends with the Fajr of latitude 45°, and the day keeps its own times.
    @Test func theLastDayOfTheFarNorthsOwnSunKeepsItsTimes() throws {
        let tromso = Coordinate(latitude: 69.6492, longitude: 18.9553)
        let last = try #require(calculator.prayerDay(
            on: noon(2026, 5, 17, osloZone), at: tromso, using: .neutral, in: osloZone
        ))
        #expect(!last.isOfLatitude45)
        #expect(dayAndClock(last.maghrib, osloZone) == "5/18/26, 12:20 AM")
        #expect(dayAndClock(last.middleOfNight, osloZone) == "5/18/26, 1:41 AM")
    }

    @Test func everyAnchorIsReachableThroughTheSubscript() throws {
        let day = try #require(calculator.prayerDay(
            on: noon(2026, 3, 14, riyadh), at: makkah, using: .neutral, in: riyadh
        ))
        let resolved = PrayerAnchor.allCases.map { day[$0] }
        #expect(Set(resolved).count == PrayerAnchor.allCases.count)
    }
}

private func noon(_ year: Int, _ month: Int, _ day: Int, _ zone: TimeZone) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = zone
    return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

private func formatter(_ format: String, _ zone: TimeZone) -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = zone
    formatter.dateFormat = format
    return formatter
}

private func clock(_ instant: Date, _ zone: TimeZone) -> String {
    formatter("h:mm a", zone).string(from: instant)
}

private func dayAndClock(_ instant: Date, _ zone: TimeZone) -> String {
    formatter("M/d/yy, h:mm a", zone).string(from: instant)
}
