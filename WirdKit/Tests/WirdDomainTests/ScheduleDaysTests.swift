import Foundation
import Testing
@testable import WirdDomain

/// The days a schedule names: of the week, of the Hijri month and of the Hijri year, each from its Maghrib.
struct ScheduleDaysTests: ScheduleBench {
    @Test func aWeeklyFilterAdmitsOnlyItsOwnDays() throws {
        let instant = try anchors().fajr.addingTimeInterval(60)
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = riyadh
        let today = try #require(
            Weekday.allCases.first { $0.calendarValue == gregorian.component(.weekday, from: instant) }
        )

        let admitted = Self.program(
            id: 9003,
            position: 1,
            from: .fajr,
            until: .dhuhr,
            weekly: WeeklyDays(days: [today])
        )
        let excluded = Self.program(
            id: 9004,
            position: 1,
            from: .fajr,
            until: .dhuhr,
            weekly: WeeklyDays(days: Weekday.allCases.filter { $0 != today })
        )

        #expect(evaluator.windowsOpen(at: instant, among: [admitted], context: context).count == 1)
        #expect(evaluator.windowsOpen(at: instant, among: [excluded], context: context).isEmpty)
    }

    @Test func aWeeklyFilterReadsTheWeekdayRolledAtMaghrib() throws {
        let night = try anchors().maghrib.addingTimeInterval(60)
        let civil = try #require(weekday(at: night))
        let religious = try #require(weekday(at: night.addingTimeInterval(6 * 60 * 60)))

        let byReligiousDay = Self.program(
            id: 9008,
            position: 1,
            from: .maghrib,
            until: .isha,
            weekly: WeeklyDays(days: [religious])
        )
        let byCivilDay = Self.program(
            id: 9009,
            position: 1,
            from: .maghrib,
            until: .isha,
            weekly: WeeklyDays(days: [civil])
        )

        #expect(civil == .wed)
        #expect(religious == .thu)
        #expect(evaluator.windowsOpen(at: night, among: [byReligiousDay], context: context).count == 1)
        #expect(evaluator.windowsOpen(at: night, among: [byCivilDay], context: context).isEmpty)
    }

    @Test func laylatAlJumuahOpensAtThursdaysMaghrib() throws {
        let thursday = try #require(prayerDay(daysFromFixture: 1))
        let night = thursday.maghrib.addingTimeInterval(60)
        let friday = Self.program(
            id: 9010,
            position: 1,
            from: .maghrib,
            until: .fajr,
            weekly: WeeklyDays(days: [.fri])
        )

        #expect(weekday(at: night) == .thu)
        #expect(evaluator.windowsOpen(at: night, among: [friday], context: context).count == 1)
    }

    @Test func aSelectorWithNoDailySectionRunsMaghribToMaghrib() throws {
        let thursday = try #require(prayerDay(daysFromFixture: 1))
        let friday = try #require(prayerDay(daysFromFixture: 2))
        let program = Self.allDay(id: 9012, weekly: WeeklyDays(days: [.fri]))

        let window = try #require(
            evaluator.windowsOpen(
                at: thursday.maghrib.addingTimeInterval(60), among: [program], context: context
            ).first
        )

        #expect(window.startAt == thursday.maghrib)
        #expect(window.endAt == friday.maghrib)
    }

    @Test func anAllDaySelectorIsShutOnTheDaysItDoesNotName() throws {
        let wednesday = try anchors()
        let program = Self.allDay(id: 9013, weekly: WeeklyDays(days: [.fri]))

        #expect(evaluator.windowsOpen(
            at: wednesday.maghrib.addingTimeInterval(60), among: [program], context: context
        ).isEmpty)
    }

    @Test func aMonthlyFilterReadsTheHijriDayRolledAtMaghrib() throws {
        let hijri = HijriCalendar.calendar(in: riyadh)
        let morning = try anchors().fajr.addingTimeInterval(60)
        let night = try anchors().isha.addingTimeInterval(60)

        let morningDay = try #require(admittingHijriDay(from: .fajr, until: .dhuhr, probe: morning))
        let nightDay = try #require(admittingHijriDay(from: .isha, until: .fajr, probe: night))

        #expect(morningDay == hijri.component(.day, from: morning))
        #expect(nightDay != hijri.component(.day, from: night))
        let nextDay = try #require(hijri.date(byAdding: .day, value: 1, to: night))
        #expect(nightDay == hijri.component(.day, from: nextDay))
    }

    @Test func aYearlyFilterAdmitsOnlyItsOwnMonths() throws {
        let instant = try anchors().fajr.addingTimeInterval(60)
        let hijri = HijriCalendar.calendar(in: riyadh)
        let month = hijri.component(.month, from: instant)
        let current = try #require(HijriMonth.allCases.first { $0.calendarValue == month })

        let admitted = Self.program(
            id: 9005,
            position: 1,
            from: .fajr,
            until: .dhuhr,
            yearly: YearlyHijriMonths(hijriMonths: [current])
        )
        let otherMonths = HijriMonth.allCases.filter { $0 != current }
        let excluded = Self.program(
            id: 9006,
            position: 1,
            from: .fajr,
            until: .dhuhr,
            yearly: YearlyHijriMonths(hijriMonths: otherMonths)
        )

        #expect(evaluator.windowsOpen(at: instant, among: [admitted], context: context).count == 1)
        #expect(evaluator.windowsOpen(at: instant, among: [excluded], context: context).isEmpty)
    }

    @Test func resetsChangesNothingTheEvaluatorSees() throws {
        let instant = try anchors().fajr.addingTimeInterval(60)
        let windows = Schedule.Reset.allCases.map { reset in
            evaluator.windowsOpen(
                at: instant,
                among: [Program(
                    id: .shipped(9007), position: 1, name: nil, arabicName: nil,
                    schedule: Schedule(
                        resets: reset,
                        daily: DailyWindow(
                            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0),
                            until: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0)
                        )
                    ),
                    practices: []
                )],
                context: context
            )
        }

        #expect(windows.allSatisfy { $0 == windows[0] })
        #expect(windows[0].count == 1)
    }
}
