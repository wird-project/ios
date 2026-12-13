import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// What the store answers about the past, and what one deletion is allowed to reach.
@MainActor
struct HistoryStoreTests {

    // MARK: - The read

    @Test func thePastReadIsNewestFirstAndStopsAtTheLimit() throws {
        let (store, _) = try freshStore()
        let entryID = UUID()
        let days = try (0 ..< 5).map { try Self.recite(day: $0, entryID: entryID, in: store) }

        let page = store.sittings.kept(limit: 3, after: nil)

        #expect(page.sittings.map(\.id) == [days[4], days[3], days[2]], "newest first, and only as many as asked")
        #expect(page.next != nil, "a bounded read says where the reader may go on from")
    }

    @Test func pagingReachesTheOlderRecordsWithoutRepeatingTheNewer() throws {
        let (store, _) = try freshStore()
        let first = UUID()
        let second = UUID()
        var written: [UUID] = []
        for day in 0 ..< 4 {
            written.append(try Self.recite(day: day, entryID: first, in: store))
            written.append(try Self.recite(day: day, entryID: second, in: store))
        }

        var read: [Sitting] = []
        var cursor: SittingPage.Cursor?
        var pages = 0
        repeat {
            let page = store.sittings.kept(limit: 3, after: cursor)
            read += page.sittings
            cursor = page.next
            pages += 1
        } while cursor != nil && pages < 10

        #expect(pages == 3, "eight records at a limit of three is three pages, and the walk ends on its own")
        #expect(Set(read.map(\.id)).count == read.count, "a page never re-reads what an earlier one already showed")
        #expect(
            Set(read.map(\.id)) == Set(written),
            "paging to the end reaches every record, including the two sharing each instant"
        )
        #expect(
            zip(read, read.dropFirst()).allSatisfy { $0.openedAt >= $1.openedAt },
            "and the walk never runs back toward the present, at a page boundary or inside one"
        )
    }

    @Test func aReadingInSharesIsListedByTheShareReadLast() throws {
        let (store, _) = try freshStore()
        let reading = Practice(
            id: .shipped(1), selection: .quranJuz(juzID: 1), goal: nil, share: Share(amount: 2, unit: .ayat), proof: []
        )
        let range = SharedRange(amount: 2, ayat: (1 ... 6).map { SharedRange.Ayah(id: $0, unit: $0) })
        var month = Sitting(
            saying: [reading], in: period(of: .own(UUID()), startingAfter: 0), at: Self.dayStart
        )
        for (day, ayah) in [(0, 2), (4, 4)] {
            let opening = Self.dayStart + Double(day) * 86400
            month = store.sittings.record(
                .read(through: ayah, range: range, opening: opening), on: reading.id, of: [reading], in: month,
                at: opening + 3600
            )
        }
        let others = try (1 ... 3).map { try Self.recite(day: $0, entryID: UUID(), in: store) }

        #expect(store.sittings.kept(limit: 2).sittings.map(\.id) == [month.id, others[2]])
        #expect(month[reading.id].openings.map(\.readAt) == [0, 4].map { Self.dayStart + $0 * 86400 + 3600 })

        store.sittings.removeOpening(at: Self.dayStart + 4 * 86400, from: month.id)
        #expect(store.sittings.kept(limit: 10).sittings.map(\.id) == others.reversed() + [month.id])
    }

    @Test func aSittingThatCannotBeReadDoesNotEndThePast() throws {
        let logs = LogBook()
        let (store, context) = try freshStore(logger: logs)
        let days = try (0 ..< 4).map { try Self.recite(day: $0, entryID: UUID(), in: store) }
        for row in try context.fetch(FetchDescriptor<RecitationRow>()) where days[2 ... 3].contains(row.id) {
            row.programCode = "later.1"
        }

        let first = store.sittings.kept(limit: 2)
        #expect(first.sittings.isEmpty && first.next != nil, "a page none of which can be read is not the last")
        let second = store.sittings.kept(limit: 2, after: first.next)
        #expect(second.sittings.map(\.id) == [days[1], days[0]] && second.next == nil)
    }

    @Test func todaysSittingIsListedWithTheRestAndAnUntimedOneStandsByWhenItWasBegun() throws {
        let (store, _) = try freshStore()
        let older = try Self.recite(day: 0, entryID: UUID(), in: store)
        let untimed = store.sittings.record(
            .setCompleted(true), on: Self.practices[0].id, of: Self.practices,
            in: Sitting(saying: Self.practices, in: .untimed(.shipped(1001)), at: Self.dayStart + 86400)
        )
        let newer = try Self.recite(day: 2, entryID: UUID(), in: store)
        let start = Date.now - 3600
        let open = ResetPeriod(
            window: ScheduleWindow(programID: .shipped(2701), startAt: start, endAt: start + 7200, hours: morningHours),
            startAt: start, endAt: start + 7200
        )
        let today = store.sittings.record(
            .setCompleted(true), on: Self.practices[0].id, of: Self.practices,
            in: Sitting(saying: Self.practices, in: open)
        )

        let order = [today.id, newer, untimed.id, older]
        #expect(store.sittings.kept(limit: 10, after: nil).sittings.map(\.id) == order)

        var finished = untimed
        for practice in Self.practices {
            finished = store.sittings.record(.setCompleted(true), on: practice.id, of: Self.practices, in: finished)
        }
        #expect(finished.endedAt != nil)
        #expect(
            store.sittings.kept(limit: 10, after: nil).sittings.map(\.id) == order,
            "finishing a sitting moved it among the others"
        )
    }

    @Test func aSittingKeepsTheDayItWasSaidUnder() throws {
        let (store, _) = try freshStore()
        var sitting = Self.sitting(day: 0, entryID: UUID())
        sitting.day = Self.dayStart
        _ = store.sittings.record(.setCompleted(true), on: Self.practices[0].id, of: Self.practices, in: sitting)

        #expect(store.sittings.kept(limit: 1, after: nil).sittings.map(\.day) == [Self.dayStart])
    }

    @Test func aPageCarriesThePortionAndTheProgressOfEveryRecordOnIt() throws {
        let (store, _) = try freshStore()
        let entryID = UUID()
        for day in 0 ..< 3 {
            _ = try Self.recite(day: day, entryID: entryID, in: store, reciting: 2)
        }

        let page = store.sittings.kept(limit: 3, after: nil)

        var checked = 0
        for sitting in page.sittings {
            #expect(sitting.portion == Self.practices)
            #expect(sitting.progress.count == 2, "the recorded counts arrive with the record, not a fetch later")
            checked += 1
        }
        #expect(checked == 3)
    }

    @Test func removingAnEntryLeavesItsSittings() throws {
        let (store, _) = try freshStore()
        let entry = store.myWird.add(.shipped(2701))
        let kept = try Self.recite(day: 0, entryID: entry.id, in: store)

        store.myWird.remove(entry.id)
        #expect(store.sittings.kept(limit: 10, after: nil).sittings.map(\.id) == [kept])
    }

    // MARK: - The delete

    @Test func aDeleteReachesOneRecordAndLeavesItsNeighboursStanding() throws {
        let (store, context) = try freshStore()
        let entryID = UUID()
        let sameSelection = try (0 ..< 3).map { try Self.recite(day: $0, entryID: entryID, in: store) }
        let samePeriod = try Self.recite(day: 1, entryID: UUID(), in: store)

        store.sittings.remove(sameSelection[1])

        let read = store.sittings.kept(limit: 10, after: nil).sittings.map(\.id)

        #expect(!read.contains(sameSelection[1]), "the record the reader chose is gone")
        #expect(read.contains(sameSelection[0]), "the day before it stands")
        #expect(read.contains(sameSelection[2]), "so does the day after")
        #expect(read.contains(samePeriod), "and so does another Program's record of the same day")
        #expect(try count(of: RecitationRow.self, in: context) == 3)
    }

    @Test func aDeleteTakesTheProgressRowsAndThePortionOfThatRecordAndNoOthers() throws {
        let (store, context) = try freshStore()
        let entryID = UUID()
        let doomed = try Self.recite(day: 0, entryID: entryID, in: store, reciting: 3)
        let kept = try Self.recite(day: 1, entryID: entryID, in: store, reciting: 2)

        store.sittings.remove(doomed)

        let orphans = try context.fetch(FetchDescriptor<PracticeProgressRow>())

        #expect(orphans.allSatisfy { $0.recitationID == kept }, "no progress row outlives the record it was written in")
        #expect(orphans.count == 2, "and its neighbour keeps every one of its own")
        #expect(try count(of: RecitationRow.self, in: context) == 1, "the portion went with the row that held it")
    }

    @Test func deletingTheLastRecordOfAnEntryLeavesTheEntryStanding() throws {
        let (store, context) = try freshStore()
        let entry = store.myWird.add(.shipped(2701))
        let only = try Self.recite(day: 0, entryID: entry.id, in: store)

        store.sittings.remove(only)

        #expect(store.myWird.entries == [entry], "destroying a record is not removing a Program")
        #expect(try count(of: EntryRow.self, in: context) == 1)
        #expect(store.sittings.kept(limit: 10, after: nil).sittings.isEmpty)
    }

    // MARK: - The ceiling: a year of daily sittings across the nine shipped Programs

    @Test func aPageCostsTheSameFetchesWhateverItsSize() throws {
        let logs = LogBook()
        let (store, context) = try freshStore(logger: logs)
        let written = try Self.year(in: context)

        let before = logs.debugs.count
        let small = store.sittings.kept(limit: 5, after: nil)
        let cost = logs.debugs.count - before
        let large = store.sittings.kept(limit: 50, after: nil)
        let largeCost = logs.debugs.count - before - cost

        #expect(written == Self.programs * Self.daysInYear, "the ceiling fixture wrote \(written) records")
        #expect(cost == 2, "a page is one fetch of rows and one of the progress written in them")
        #expect(largeCost == cost, "ten times the page costs the same two — progress never fans out per record")
        #expect(small.sittings.count == 5)
        #expect(large.sittings.count == 50)
        #expect(
            large.sittings.allSatisfy { !$0.progress.isEmpty },
            "and the batched read still carries what each record holds"
        )
        #expect(large.sittings.first?.openedAt == small.sittings.first?.openedAt, "both start newest")
    }

    // MARK: - Fixtures

    private static let goal = Goal(count: 33, open: false)
    private static let dayStart = Date(timeIntervalSince1970: 1_787_100_000)
    private static let programs = 9
    private static let daysInYear = 365

    private static let practices: [Practice] = (1 ... 3).map { index in
        Practice(id: .shipped(1100 + index), selection: .dhikr(dhikrID: index), goal: goal, proof: [])
    }

    @discardableResult
    private static func recite(
        day: Int,
        entryID: UUID,
        in store: UserStores,
        reciting count: Int = 1
    ) throws -> UUID {
        var sitting = sitting(day: day, entryID: entryID)
        for practice in practices.prefix(count) {
            sitting = store.sittings.record(.setCompleted(true), on: practice.id, of: practices, in: sitting)
        }
        return sitting.id
    }

    private static func sitting(day: Int, entryID: UUID) -> Sitting {
        let period = period(of: .shipped(2701), entry: entryID, startingAfter: Double(day) * 86400)
        return Sitting(saying: practices, in: period, at: period.startAt)
    }

    /// A year of daily sittings across nine Programs, inserted as rows rather than recited act by act.
    private static func year(in context: ModelContext) throws -> Int {
        let entries = (0 ..< programs).map { _ in UUID() }
        var written = 0

        for day in 0 ..< daysInYear {
            for entryID in entries {
                let row = try RecitationRow(sitting(day: day, entryID: entryID))
                context.insert(row)
                for practice in practices {
                    try context.insert(PracticeProgressRow(
                        recitationID: row.id,
                        practiceID: practice.id,
                        progress: PracticeProgress(count: 33, isCompleted: true)
                    ))
                }
                written += 1
            }
        }
        try context.save()
        return written
    }
}
