import Foundation
import Testing
@testable import WirdDomain

/// Which windows are open at an instant.
struct ScheduleEvaluatorTests: ScheduleBench {

    // MARK: - The four instants the plan names

    @Test func justAfterFajrOpensWakingAfterFajrAndMorningInCorpusOrder() throws {
        let instant = try anchors().fajr.addingTimeInterval(60)

        #expect(openIDs(at: instant) == [.shipped(101), .shipped(2501), .shipped(2701)])
    }

    @Test func justAfterDhuhrOpensOnlyTheAfterDhuhrProgram() throws {
        let instant = try anchors().dhuhr.addingTimeInterval(60)

        #expect(openIDs(at: instant) == [.shipped(2502)])
    }

    @Test func justAfterIshaOpensTheTwoNightPrograms() throws {
        let instant = try anchors().isha.addingTimeInterval(60)

        #expect(openIDs(at: instant) == [.shipped(2505), .shipped(2801)])
    }

    @Test func atOneInTheMorningTheOpenWindowsStartedYesterday() throws {
        let instant = try instant(hour: 1)
        let open = evaluator.windowsOpen(at: instant, among: Self.shipped, context: context)

        #expect(open.map(\.programID) == [.shipped(2505), .shipped(2801)])
        #expect(open.allSatisfy { $0.startAt < startOfFixtureDay() })
    }

    /// Where the sun does not set for ten weeks, each day still brings its Programs.
    @Test func everyDayOfTheMidnightSunHasItsWindow() throws {
        let tromso = EvaluationContext(
            coordinate: Coordinate(latitude: 69.6492, longitude: 18.9553), parameters: .neutral,
            timeZone: try #require(TimeZone(identifier: "Europe/Oslo"))
        )
        let start = try #require(riyadhCalendar.date(from: DateComponents(year: 2026, month: 5, day: 1)))
        let windows = evaluator.windowsStarting(
            from: start, until: start + 100 * 86400,
            among: [Self.program(id: 2701, position: 1, from: .fajr, until: .dhuhr)], context: tromso
        )

        #expect(windows.count == 100)
        #expect(zip(windows, windows.dropFirst()).allSatisfy { $0.endAt < $1.startAt })
    }

    // MARK: - The rules that make those answers correct

    @Test func ishaToFajrIsOneWindowEndingAtTheNextFajr() throws {
        let today = try anchors()
        let instant = today.isha.addingTimeInterval(60)
        let window = try #require(
            evaluator.windowsOpen(at: instant, among: Self.shipped, context: context)
                .first { $0.programID == .shipped(2505) }
        )
        let tomorrow = try #require(prayerDay(daysFromFixture: 1))

        #expect(window.startAt == today.isha)
        #expect(window.endAt == tomorrow.fajr)
    }

    @Test func twoProgramsSharingAWindowAreTwoWindowsWithDistinctIdentities() throws {
        let instant = try anchors().isha.addingTimeInterval(60)
        let open = evaluator.windowsOpen(at: instant, among: Self.shipped, context: context)

        #expect(open.count == 2)
        #expect(open[0].startAt == open[1].startAt)
        #expect(open[0].endAt == open[1].endAt)
        #expect(open[0].id != open[1].id)
    }

    @Test func identitySurvivesATimezoneChange() throws {
        let instant = try anchors().dhuhr.addingTimeInterval(60)
        let elsewhere = EvaluationContext(
            coordinate: makkah, parameters: .neutral, timeZone: try #require(TimeZone(identifier: "Europe/Paris"))
        )

        let here = evaluator.windowsOpen(at: instant, among: Self.shipped, context: context)
        let there = evaluator.windowsOpen(at: instant, among: Self.shipped, context: elsewhere)

        #expect(here.map(\.id) == there.map(\.id))
    }

    @Test func anAnchorToItselfIsAWholeCycle() throws {
        let program = Self.program(id: 9001, position: 1, from: .maghrib, until: .maghrib)
        let today = try anchors()
        let instant = today.maghrib.addingTimeInterval(60)
        let window = try #require(
            evaluator.windowsOpen(at: instant, among: [program], context: context).first
        )
        let tomorrow = try #require(prayerDay(daysFromFixture: 1))

        #expect(window.startAt == today.maghrib)
        #expect(window.endAt == tomorrow.maghrib)
    }

    @Test func aProgramWithNoDailySectionYieldsNothing() throws {
        let program = Program(
            id: .shipped(9002), position: 1, name: "Unbounded", arabicName: nil,
            schedule: Schedule(resets: .daily, daily: nil), practices: []
        )
        let instant = try anchors().dhuhr.addingTimeInterval(60)

        #expect(evaluator.windowsOpen(at: instant, among: [program], context: context).isEmpty)
    }
}
