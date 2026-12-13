import Foundation
import Testing
@testable import WirdDomain

/// The windows that open over some days.
struct ScheduleRangeTests: ScheduleBench {

    // MARK: - A bounded multi-day read

    @Test func aRangeThatEndsWhereItBeginsYieldsNothing() throws {
        let isha = try anchors().isha

        #expect(evaluator.windowsStarting(
            from: isha, until: isha, among: Self.shipped, context: context
        ).isEmpty)
        #expect(evaluator.windowsStarting(
            from: isha, until: isha.addingTimeInterval(-60), among: Self.shipped, context: context
        ).isEmpty)
    }

    @Test func aDailyProgramOpensOncePerDayAcrossTheRange() throws {
        let program = Self.program(id: 9201, position: 1, from: .fajr, until: .dhuhr)
        let start = startOfFixtureDay()
        let end = try #require(riyadhCalendar.date(byAdding: .day, value: 5, to: start))

        let windows = evaluator.windowsStarting(from: start, until: end, among: [program], context: context)
        let fajrs = try (0 ..< 5).map { try #require(prayerDay(daysFromFixture: $0)).fajr }

        #expect(windows.map(\.startAt) == fajrs)
    }

    @Test func aWeeklyProgramOpensOnlyOnTheDaysItNames() throws {
        let program = Self.program(
            id: 9202,
            position: 1,
            from: .fajr,
            until: .dhuhr,
            weekly: WeeklyDays(days: [.fri])
        )
        let start = startOfFixtureDay()
        let end = try #require(riyadhCalendar.date(byAdding: .day, value: 14, to: start))

        let windows = evaluator.windowsStarting(from: start, until: end, among: [program], context: context)

        #expect(windows.count == 2)
        #expect(windows.allSatisfy { weekday(at: $0.startAt) == .fri })
    }

    @Test func twoProgramsOpeningTogetherComeBackInCorpusOrder() throws {
        let isha = try anchors().isha
        let windows = evaluator.windowsStarting(
            from: isha.addingTimeInterval(-60),
            until: isha.addingTimeInterval(60),
            among: Self.shipped,
            context: context
        )

        #expect(windows.map(\.programID) == [.shipped(2505), .shipped(2801)])
        #expect(windows[0].startAt == windows[1].startAt)
    }

    @Test func aWindowIsCarriedByItsStartAndNotByAnInstantInsideIt() throws {
        let program = Self.program(id: 9203, position: 1, from: .isha, until: .fajr)
        let isha = try anchors().isha

        let fromTheStart = evaluator.windowsStarting(
            from: isha, until: isha.addingTimeInterval(60 * 60), among: [program], context: context
        )
        let fromInside = evaluator.windowsStarting(
            from: isha.addingTimeInterval(60 * 60),
            until: isha.addingTimeInterval(2 * 60 * 60),
            among: [program],
            context: context
        )

        #expect(fromTheStart.map(\.startAt) == [isha])
        #expect(fromInside.isEmpty)
    }

    // MARK: - An untimed Program

    @Test func anUntimedProgramNeverOpensAWindowAndItsPeriodNeverEnds() throws {
        let untimed = Program(
            id: .shipped(1001), position: 10, name: nil, arabicName: nil, schedule: nil, practices: []
        )
        let among = Self.shipped + [untimed]
        let start = startOfFixtureDay()
        let end = try #require(riyadhCalendar.date(byAdding: .day, value: 35, to: start))
        var checked = 0

        for hour in 0 ..< 24 {
            let instant = try instant(hour: hour)
            #expect(!evaluator.windowsOpen(at: instant, among: among, context: context).contains {
                $0.programID == untimed.id
            })
            #expect(evaluator.period(for: untimed, at: instant, context: nil) == .untimed(untimed.id))
            checked += 1
        }
        let starting = evaluator.windowsStarting(from: start, until: end, among: among, context: context)

        #expect(checked == 24, "the sweep walked \(checked) hours, so it proved nothing about the rest of the day")
        #expect(!starting.isEmpty, "the shipped fixtures opened no window in 35 days, so their absence proves nothing")
        #expect(!starting.contains { $0.programID == untimed.id }, "an untimed Program opened a window")
    }
}
