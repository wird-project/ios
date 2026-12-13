import Foundation
import Testing
@testable import WirdDomain

/// A Wednesday in Makkah, 19 August 2026, and Programs as the corpus times them.
protocol ScheduleBench {}

extension ScheduleBench {
    var evaluator: ScheduleEvaluator { ScheduleEvaluator() }
    var makkah: Coordinate { Coordinate(latitude: 21.4225, longitude: 39.8262) }
    var riyadh: TimeZone { TimeZone(identifier: "Asia/Riyadh")! }

    var context: EvaluationContext {
        EvaluationContext(coordinate: makkah, parameters: .neutral, timeZone: riyadh)
    }

    static var shipped: [Program] { [
        program(id: 101, position: 1, from: .fajr, until: .sunrise),
        program(id: 2501, position: 2, from: .fajr, until: .dhuhr),
        program(id: 2502, position: 3, from: .dhuhr, until: .asr),
        program(id: 2503, position: 4, from: .asr, until: .maghrib),
        program(id: 2504, position: 5, from: .maghrib, until: .isha),
        program(id: 2505, position: 6, from: .isha, until: .fajr),
        program(id: 2701, position: 7, from: .fajr, until: .dhuhr),
        program(id: 2702, position: 8, from: .asr, until: .isha),
        program(id: 2801, position: 9, from: .isha, until: .fajr),
    ] }

    static func program(
        id: Int,
        position: Int,
        from: PrayerAnchor,
        until: PrayerAnchor,
        weekly: WeeklyDays? = nil,
        monthly: MonthlyHijriDays? = nil,
        yearly: YearlyHijriMonths? = nil
    ) -> Program {
        Program(
            id: .shipped(id), position: position, name: nil, arabicName: nil,
            schedule: Schedule(
                resets: .daily,
                daily: DailyWindow(
                    from: AnchoredTime(anchor: from, offsetMinutes: 0),
                    until: AnchoredTime(anchor: until, offsetMinutes: 0)
                ),
                weekly: weekly,
                monthly: monthly,
                yearly: yearly
            ),
            practices: []
        )
    }

    static func allDay(
        id: Int,
        weekly: WeeklyDays? = nil,
        monthly: MonthlyHijriDays? = nil,
        yearly: YearlyHijriMonths? = nil
    ) -> Program {
        Program(
            id: .shipped(id), position: 1, name: nil, arabicName: nil,
            schedule: Schedule(resets: .daily, daily: nil, weekly: weekly, monthly: monthly, yearly: yearly),
            practices: []
        )
    }

    static func hours(
        _ from: PrayerAnchor,
        _ minutes: Int,
        _ end: PrayerAnchor,
        _ endMinutes: Int
    ) -> DailyWindow {
        DailyWindow(
            from: AnchoredTime(anchor: from, offsetMinutes: minutes),
            until: AnchoredTime(anchor: end, offsetMinutes: endMinutes)
        )
    }

    /// The one window a week has of a Program of one day, at the reader's hours.
    func ownWindow(of program: Program, _ own: DailyWindow) throws -> ScheduleWindow {
        let entry = MyWirdEntry(entry: Entry(programID: program.id, position: 0, time: own), program: program)
        let start = startOfFixtureDay()
        let windows = evaluator.windowsStarting(from: start, until: start + 7 * 86400, among: [entry], context: context)
        #expect(windows.count == 1)
        return try #require(windows.first)
    }

    func openIDs(at instant: Date) -> [ContentID] {
        evaluator.windowsOpen(at: instant, among: Self.shipped, context: context).map(\.programID)
    }

    func admittingHijriDay(from: PrayerAnchor, until: PrayerAnchor, probe: Date) -> Int? {
        (1 ... 30).first { day in
            let program = Self.program(
                id: 9100 + day, position: 1, from: from, until: until,
                monthly: MonthlyHijriDays(hijriDays: [day])
            )
            return !evaluator.windowsOpen(at: probe, among: [program], context: context).isEmpty
        }
    }

    var riyadhCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = riyadh
        return calendar
    }

    func weekday(at instant: Date) -> Weekday? {
        let value = riyadhCalendar.component(.weekday, from: instant)
        return Weekday.allCases.first { $0.calendarValue == value }
    }

    func startOfFixtureDay() -> Date {
        riyadhCalendar.date(from: DateComponents(year: 2026, month: 8, day: 19))!
    }

    func instant(hour: Int) throws -> Date {
        try #require(riyadhCalendar.date(from: DateComponents(year: 2026, month: 8, day: 19, hour: hour)))
    }

    func prayerDay(daysFromFixture days: Int) -> PrayerDay? {
        guard let date = riyadhCalendar.date(byAdding: .day, value: days, to: startOfFixtureDay()) else {
            return nil
        }
        return AdhanPrayerTimes().prayerDay(on: date, at: makkah, using: .neutral, in: riyadh)
    }

    func anchors() throws -> PrayerDay {
        try #require(prayerDay(daysFromFixture: 0))
    }
}
