import Foundation
import Testing
import UserNotifications
@testable import Wird
import WirdDomain
import WirdStore

/// Which reminders get one of the places iOS has, and what they are called.
@MainActor
struct ReminderPlannerTests {
    @Test func eachProgramHasItsNextReminderHoweverFarAndTheLastIsWhereTheNearOnesEnd() async throws {
        let far = Bench.onceAYear(id: 1, month: .ramadan, day: 27)
        for daily in [[], Bench.everyHour(count: 1), Bench.everyHour(count: 9)] {
            let bench = try Bench(programs: daily + [far])
            bench.remindEvery(Reminder(first: 0))
            await bench.rebuild()

            let requests = bench.center.requests
            let ofTheYear = requests.filter { $0.content.title == "PROGRAM 1" }
            #expect(ofTheYear.count == 1, "a Program of one night a year is reminded of only where the app is opened")
            let firesAt = try #require(ofTheYear.first.flatMap(bench.fireDate(of:)))
            #expect(firesAt > Date.noonInMakkah + Double(ReminderPlanner.horizonDays) * 86400)
            #expect(requests.count == min(ReminderPlanner.budget, daily.count * ReminderPlanner.horizonDays + 1))

            let dates = bench.fireDates()
            #expect(bench.scheduler.horizon == (daily.isEmpty ? firesAt : dates.dropLast().last))
            let last = requests.filter { $0.content.body == "Open Wird to keep your reminders coming." }
            #expect(last.compactMap(bench.fireDate(of:)) == [bench.scheduler.horizon])
        }
    }

    @Test func wordsMadeOfSpacesLeaveTheProgramsName() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        bench.remindEvery(Reminder(first: 0, words: " \n"))
        await bench.rebuild()
        #expect(bench.center.requests.first?.content.title == "PROGRAM 1")
    }
}
