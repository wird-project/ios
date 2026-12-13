import Foundation
import Testing
@testable import WirdDomain

struct DayFeedTests {
    private let evaluator = ScheduleEvaluator()
    private let makkah = Coordinate(latitude: 21.4225, longitude: 39.8262)
    private let riyadh = TimeZone(identifier: "Asia/Riyadh")!

    private var context: EvaluationContext {
        EvaluationContext(coordinate: makkah, parameters: .neutral, timeZone: riyadh)
    }

    @Test func midMorningShowsTheMorningOpenThenEveryPrayerRoundToFajr() throws {
        let instant = try at(hour: 9)
        let feed = try feed(at: instant, among: Self.round)

        #expect(feed.now.map(\.programID) == [.shipped(2501), .shipped(2701)])
        #expect(feed.allDay.map(\.programID) == [.shipped(1)])
        #expect(feed.ended.map(\.programID) == [
            .shipped(2702),
            .shipped(2504),
            .shipped(2505),
            .shipped(2801),
            .shipped(101),
        ])
        #expect(feed.coming.map(\.prayer) == [.dhuhr, .asr, .maghrib, .isha, .fajr])
        #expect(feed.coming.last?.windows.map(\.programID) == [.shipped(101), .shipped(2501), .shipped(2701)])
        #expect(feed.later.isEmpty)
    }

    @Test func theDayTurnsAtMaghribInsideTheFeed() throws {
        let feed = try feed(at: try at(hour: 9), among: Self.round)
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: feed.today))

        for part in feed.coming {
            let expected = [.dhuhr, .asr].contains(part.prayer) ? feed.today : tomorrow
            #expect(calendar.isDate(part.day, inSameDayAs: expected), "\(part.prayer)")
        }
    }

    @Test func afterMaghribTodayIsTheNextDayAndTheEveningIsOpen() throws {
        let morning = try feed(at: try at(hour: 9), among: Self.round)
        let night = try feed(at: try at(hour: 19, minute: 30), among: Self.round)

        #expect(!calendar.isDate(night.today, inSameDayAs: morning.today))
        #expect(night.now.map(\.programID) == [.shipped(2702), .shipped(2504)])
        #expect(night.ended.isEmpty)
    }

    @Test func whatHasOpenedAgainIsNoLongerEnded() throws {
        let feed = try feed(at: try at(hour: 17), among: Self.round)

        #expect(feed.now.map(\.programID) == [.shipped(2503), .shipped(2702)])
        #expect(!feed.ended.map(\.programID).contains(.shipped(2702)))
    }

    @Test func everyProgramComesRoundExactlyOnce() throws {
        for hour in 0 ..< 24 {
            let feed = try feed(at: try at(hour: hour), among: Self.round)
            let coming = feed.coming.flatMap(\.windows).map(\.programID)
            #expect(Set(coming) == Set(Self.round.map(\.id)).subtracting([.shipped(1)]), "hour \(hour)")
            #expect(coming.count == Set(coming).count, "hour \(hour)")
        }
    }

    @Test func aProgramOfAnotherDayStandsUnderItsOwnDate() throws {
        let friday = Self.program(2, from: .maghrib, until: .maghrib, weekly: [.fri])
        let arafah = Self.program(
            11901, from: .fajr, until: .maghrib, monthly: [9], yearly: [.dhuAlHijjah]
        )
        let feed = try feed(at: try at(hour: 9), among: [arafah, friday])

        #expect(feed.coming.isEmpty)
        #expect(feed.later.flatMap(\.windows).map(\.programID) == [.shipped(2), .shipped(11901)])
        #expect(try calendar.component(.weekday, from: #require(feed.later.first).day) == 6)

        let parts = try HijriCalendar.calendar(in: riyadh)
            .dateComponents([.day, .month], from: #require(feed.later.last).day)
        #expect(parts.day == 9)
        #expect(parts.month == 12)
    }

    @Test func atTheInstantAPrayerComesWhatItOpensIsNowAndWhatItEndsIsEnded() throws {
        let dhuhr = try prayers().dhuhr
        let feed = try feed(at: dhuhr, among: Self.round)

        #expect(feed.now.map(\.programID) == [.shipped(2502)])
        #expect(feed.ended.suffix(2).map(\.programID) == [.shipped(2501), .shipped(2701)])
        #expect(feed.coming.last?.prayer == .dhuhr)
        #expect(feed.coming.flatMap(\.windows).allSatisfy { $0.startAt > dhuhr })
    }

    @Test func atTheInstantOfMaghribADayBeginsInWhichNothingHasEnded() throws {
        let feed = try feed(at: try prayers().maghrib, among: Self.round)

        #expect(feed.now.map(\.programID) == [.shipped(2702), .shipped(2504)])
        #expect(feed.ended.isEmpty)
    }

    @Test func aProgramOfAnotherDayJoinsThePrayersOnceItIsLessThanADayAway() throws {
        let friday = Self.program(9101, from: .dhuhr, until: .asr, weekly: [.fri])
        let opens = try prayers(day: 21).dhuhr
        let aDayBefore = try feed(at: opens - 86400, among: [friday])
        let aSecondLater = try feed(at: opens - 86400 + 1, among: [friday])

        #expect(aDayBefore.later.flatMap(\.windows).map(\.startAt) == [opens] && aDayBefore.coming.isEmpty)
        #expect(aSecondLater.coming.flatMap(\.windows).map(\.startAt) == [opens] && aSecondLater.later.isEmpty)
    }

    @Test func aWeeklyProgramJoinsThePrayersOnTheDayBeforeItAndOpensAllDay() throws {
        let friday = Self.program(2, from: .maghrib, until: .maghrib, weekly: [.fri])
        let thursday = try feed(at: try at(day: 20, hour: 9), among: [friday])
        let onFriday = try feed(at: try at(day: 21, hour: 9), among: [friday])

        #expect(thursday.coming.map(\.prayer) == [.maghrib])
        #expect(onFriday.allDay.map(\.programID) == [.shipped(2)])
        #expect(onFriday.later.flatMap(\.windows).map(\.programID) == [.shipped(2)])
    }

    @Test func aNightAnchorIsToldByIsha() throws {
        let traveller = Self.program(10301, from: .lastThirdOfNight, until: .fajr)
        let feed = try feed(at: try at(hour: 9), among: [traveller])

        #expect(feed.coming.map(\.prayer) == [.isha])
    }

    @Test func anUntimedProgramIsNowhereInTheDay() throws {
        let untimed = Program(id: .shipped(1001), position: 1, name: nil, arabicName: nil, schedule: nil, practices: [])
        let feed = try feed(at: try at(hour: 9), among: [untimed])

        #expect(feed.now.isEmpty && feed.allDay.isEmpty && feed.coming.isEmpty && feed.later.isEmpty)
    }

    @Test func withNoPlaceTheRoundStandsUnderItsPrayersFromFajr() throws {
        let friday = Self.program(2, from: .maghrib, until: .maghrib, weekly: [.fri])
        let round = evaluator.unplacedRound(at: try at(hour: 9), among: Self.round + [friday], in: riyadh)

        #expect(round.parts.map(\.prayer) == [.fajr, .dhuhr, .asr, .maghrib, .isha])
        #expect(round.parts.first?.items.map(\.id) == [.shipped(101), .shipped(2501), .shipped(2701)])
        #expect(!round.parts.flatMap(\.items).contains { $0.id == .shipped(1) })
        #expect(round.later.map { $0.items.map(\.id) } == [[.shipped(2)]])
        #expect(try calendar.component(.weekday, from: #require(round.later.first).day) == 6)
    }

    @Test func anEntryStandsAtTheReadersOwnHoursAndOneProgramMayHaveTwo() throws {
        let morning = Self.program(2701, from: .fajr, until: .dhuhr)
        let afterIsha = DailyWindow(
            from: AnchoredTime(anchor: .isha, offsetMinutes: 30), until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
        )
        let asItStands = MyWirdEntry(entry: Entry(programID: morning.id, position: 0), program: morning)
        let moved = MyWirdEntry(entry: Entry(programID: morning.id, position: 1, time: afterIsha), program: morning)
        let feed = try #require(evaluator.feed(at: try at(hour: 9), among: [asItStands, moved], context: context))

        #expect(feed.now.map(\.entryID) == [asItStands.id])
        #expect(feed.coming.map(\.prayer) == [.isha, .fajr])
        #expect(feed.coming.flatMap(\.windows).map(\.entryID) == [moved.id, asItStands.id])
    }

    @Test func theReadersOwnHoursKeepTheProgramsDay() throws {
        let friday = Self.program(2, from: .maghrib, until: .maghrib, weekly: [.fri])
        let afternoon = DailyWindow(
            from: AnchoredTime(anchor: .asr, offsetMinutes: 0), until: AnchoredTime(anchor: .maghrib, offsetMinutes: 0)
        )
        let entry = MyWirdEntry(entry: Entry(programID: friday.id, position: 0, time: afternoon), program: friday)
        let window = try #require(evaluator.windowsStarting(
            from: try at(hour: 9), until: try at(day: 25, hour: 9), among: [entry], context: context
        ).first)

        #expect(calendar.component(.weekday, from: window.startAt) == 6)
        #expect(calendar.isDate(window.startAt, inSameDayAs: window.endAt))
    }

    // MARK: - Fixtures

    private static let round: [Program] = [
        program(1, from: .maghrib, until: .maghrib),
        program(101, from: .fajr, until: .sunrise),
        program(2501, from: .fajr, until: .dhuhr),
        program(2502, from: .dhuhr, until: .asr),
        program(2503, from: .asr, until: .maghrib),
        program(2504, from: .maghrib, until: .isha),
        program(2505, from: .isha, until: .fajr),
        program(2701, from: .fajr, until: .dhuhr),
        program(2702, from: .asr, until: .isha),
        program(2801, from: .isha, until: .fajr),
    ]

    private static func program(
        _ id: Int,
        from: PrayerAnchor,
        until: PrayerAnchor,
        weekly: [Weekday]? = nil,
        monthly: [Int]? = nil,
        yearly: [HijriMonth]? = nil
    ) -> Program {
        Program(
            id: .shipped(id), position: id, name: nil, arabicName: nil,
            schedule: Schedule(
                resets: .daily,
                daily: DailyWindow(
                    from: AnchoredTime(anchor: from, offsetMinutes: 0),
                    until: AnchoredTime(anchor: until, offsetMinutes: 0)
                ),
                weekly: weekly.map(WeeklyDays.init(days:)),
                monthly: monthly.map(MonthlyHijriDays.init(hijriDays:)),
                yearly: yearly.map(YearlyHijriMonths.init(hijriMonths:))
            ),
            practices: []
        )
    }

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = riyadh
        return calendar
    }

    private func at(day: Int = 18, hour: Int, minute: Int = 0) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: 8, day: day, hour: hour, minute: minute)))
    }

    private func prayers(day: Int = 18) throws -> PrayerDay {
        try #require(AdhanPrayerTimes().prayerDay(on: at(day: day, hour: 0), at: makkah, using: .neutral, in: riyadh))
    }

    private func feed(at instant: Date, among programs: [Program]) throws -> DayFeed {
        try #require(evaluator.feed(at: instant, among: programs, context: context))
    }
}
