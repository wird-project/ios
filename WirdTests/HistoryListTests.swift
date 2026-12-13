import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// History, read a page at a time, and what a removal leaves.
@MainActor
struct HistoryListTests {
    @Test func historyIsReadAPageAtATimeToItsEnd() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        let program = try #require(app.stores.library.programs.first { $0.id == .shipped(1001) })
        for _ in 0 ..< 60 {
            let opening = try #require(app.openings.reading(program, as: nil, again: true))
            app.openings.record(.setCompleted(true), on: program.practices[0].id, in: opening)
        }

        var list = HistoryList()
        #expect(!list.isRead && list.next == nil)
        list.read(app.stores.sittings)
        let programs = [program.id: program]
        #expect(list.days(of: programs, dayOf: app.times.day).flatMap(\.rows).count == 50)
        #expect(list.next != nil && list.isRead)
        list.readMore(app.stores.sittings)
        #expect(list.next == nil)

        let rows = list.days(of: programs, dayOf: app.times.day).flatMap(\.rows)
        #expect(rows.count == 60 && rows.map(\.saidAt) == rows.map(\.saidAt).sorted(by: >))
        #expect(list.days(of: [:], dayOf: app.times.day).isEmpty, "a Program that is gone")

        app.stores.sittings.remove(rows[0].sitting.id)
        list.read(app.stores.sittings)
        let left = list.days(of: programs, dayOf: app.times.day).flatMap(\.rows)
        #expect(left.count == 59, "read again, it is as long as before")
    }

    @Test func onlyAWholeReadingWhoseTimeIsOpenIsNotReadAgainOnceItIsRemoved() throws {
        var now = Date.noonInMakkah
        let app = AppModels.bundledPreview(language: .english) { now }
        app.stores.myWird.add(.shipped(2701))
        let entry = try #require(app.stores.myWird.programs.first), practices = entry.program.practices
        var opening = try #require(app.openings.reading(entry.program, as: entry))
        for practice in practices.dropLast() {
            opening = app.openings.record(.setCompleted(true), on: practice.id, in: opening)
        }
        #expect(!app.openings.isOpenAgain(without: opening.sitting), "Today shows it as begun, and then as to come")
        opening = app.openings.record(.setCompleted(true), on: practices[practices.count - 1].id, in: opening)
        #expect(app.openings.isOpenAgain(without: opening.sitting))

        let unplaced = try #require(app.openings.reading(entry.program, as: nil, again: true)).sitting
        #expect(!app.openings.isOpenAgain(without: unplaced))
        now += 12 * 3600
        #expect(!app.openings.isOpenAgain(without: opening.sitting), "its time is over")
        now = .noonInMakkah
        app.stores.myWird.remove(entry.id)
        #expect(!app.openings.isOpenAgain(without: opening.sitting), "it is not on Today")
    }

    /// A reading of a month is one sitting with a row for each share, and the other days stand between them.
    @Test func theSharesOfAMonthStandAmongTheDaysReadAndNeverBeforeThem() {
        let today = Date.noonInMakkah
        let month = Sitting(
            id: UUID(), programID: .shipped(1), entryID: nil, openedAt: today - 20 * 86400,
            periodStart: today - 20 * 86400, periodEnd: today + 86400, begunAt: today - 20 * 86400, endedAt: nil,
            isCarriedOver: false, portion: [], progress: [.shipped(1): PracticeProgress(place: 40, openings: [
                PracticeProgress.Opening(
                    openedAt: today - 20 * 86400, fromAyahID: 1, throughAyahID: 20, isRead: true
                ),
                PracticeProgress.Opening(
                    openedAt: today, fromAyahID: 21, throughAyahID: 40, isRead: true, readAt: today + 3600
                ),
            ])]
        )
        let others = [1, 2].map {
            Sitting(saying: [], in: .untimed(.shipped(1)), at: today - Double($0) * 86400)
        }

        let part = HistoryDay.days(of: [month] + others, since: others[1].openedAt)
        #expect(part.map(\.rows.count) == [1, 1, 1], "what is older waits for the sittings between")
        #expect(part.first?.rows.first?.saidAt == today + 3600, "it was read later than its time began")
        let whole = HistoryDay.days(of: [month] + others)
        #expect(whole.count == 4 && whole.last?.rows.first?.saidAt == today - 20 * 86400)
    }

    @Test func afterARemovalTheNextRowIsReadThenTheOneBeforeThenTheNextDay() {
        let today = Date.noonInMakkah, yesterday = today - 86400
        let days = [day(today, 3), day(yesterday, 1)]
        let (first, second, third) = (days[0].rows[0].id, days[0].rows[1].id, days[0].rows[2].id)
        #expect(days.stop(after: first) == .row(second))
        #expect(days.stop(after: third) == .row(first) || days.stop(after: third) == .row(second))
        #expect([day(today, 1), day(yesterday, 2)].stop(after: day(today, 1).rows[0].id) == .empty)

        let alone = [day(today, 1), day(yesterday, 1)]
        #expect(alone.stop(after: alone[0].rows[0].id) == .day(yesterday))
        #expect(alone.stop(after: alone[1].rows[0].id) == .day(today))
        #expect([alone[0]].stop(after: alone[0].rows[0].id) == .empty)
    }

    private func day(_ day: Date, _ count: Int) -> HistoryDay {
        HistoryDay(day: day, rows: (0 ..< count).map { _ in
            HistoryRow(sitting: Sitting(saying: [], in: .untimed(.shipped(1)), at: day), opening: nil, day: day)
        })
    }
}
