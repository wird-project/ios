import Foundation
import Testing
@testable import WirdDomain

/// What the schedule says at the very instant a time comes.
extension ScheduleEvaluatorTests {
    @Test func aWindowIsOpenFromItsFirstInstantAndShutAtItsLast() throws {
        let today = try anchors()

        #expect(openIDs(at: today.fajr) == [.shipped(101), .shipped(2501), .shipped(2701)])
        #expect(openIDs(at: today.dhuhr) == [.shipped(2502)])
        #expect(openIDs(at: today.dhuhr - 1) == [.shipped(2501), .shipped(2701)])
    }

    @Test func aWindowThatStartsAsARangeEndsIsNotInIt() throws {
        let isha = try anchors().isha

        #expect(evaluator.windowsStarting(
            from: isha - 60, until: isha, among: Self.shipped, context: context
        ).isEmpty)
    }

    @Test func aPeriodBeginsWithTheFirstInstantOfItsWindow() throws {
        let program = Self.program(id: 2502, position: 1, from: .dhuhr, until: .asr)
        let today = try anchors(), yesterday = try #require(prayerDay(daysFromFixture: -1))

        #expect(evaluator.period(for: program, at: today.dhuhr, context: context).startAt == today.dhuhr)
        #expect(evaluator.period(for: program, at: today.dhuhr - 1, context: context).startAt == yesterday.dhuhr)
    }

    @Test func hoursFromATimeToItselfLastUntilItComesRoundAgain() throws {
        let morning = Self.program(id: 2701, position: 1, from: .fajr, until: .dhuhr)
        let own = Self.hours(.maghrib, 0, .maghrib, 0)
        let entry = MyWirdEntry(entry: Entry(programID: morning.id, position: 0, time: own), program: morning)
        let today = try anchors(), tomorrow = try #require(prayerDay(daysFromFixture: 1))
        let window = try #require(
            evaluator.windowsOpen(at: today.maghrib, among: [entry], context: context).first
        )

        #expect(window.startAt == today.maghrib && window.endAt == tomorrow.maghrib && window.hours == own)
    }

    @Test func hoursThatReachTheMaghribOfTheDayTheProgramChoseStayAndThoseThatStartAtItGiveWay() throws {
        let friday = Self.allDay(id: 9001, weekly: WeeklyDays(days: [.fri]))
        let thursday = try #require(prayerDay(daysFromFixture: 1)), next = try #require(prayerDay(daysFromFixture: 2))
        let toMaghrib = Int(next.maghrib.timeIntervalSince(next.asr) / 60)
        try #require(next.asr + Double(toMaghrib) * 60 == next.maghrib)

        let reaching = try ownWindow(of: friday, Self.hours(.dhuhr, 0, .asr, toMaghrib))
        #expect(reaching.endAt == next.maghrib && reaching.hours == Self.hours(.dhuhr, 0, .asr, toMaghrib))

        let starting = try ownWindow(of: friday, Self.hours(.asr, toMaghrib, .asr, toMaghrib + 30))
        #expect(starting.startAt == thursday.maghrib && starting.endAt == next.maghrib)
    }
}
