import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct SittingStoreTests {

    // MARK: - What one act keeps

    @Test func aSittingIsKeptFromItsFirstActAndNotBefore() throws {
        let (store, context) = try freshStore()
        let draft = Sitting(saying: Self.practices, in: Self.morning)

        #expect(store.sittings.sittings(in: Self.morning).isEmpty)
        #expect(try count(of: RecitationRow.self, in: context) == 0)

        let kept = store.say(.advance(1, toward: Self.goal), 0, in: draft)

        #expect(kept.id == draft.id)
        #expect(store.sittings.sittings(in: Self.morning) == [kept])
    }

    @Test func aCountMovesNoReminderUntilItFinishesThePracticeOrTheSittingIsRemoved() throws {
        let (store, _) = try freshStore()
        var sitting = Sitting(saying: Self.practices, in: Self.morning)
        sitting = store.say(.advance(1, toward: Self.goal), 0, in: sitting)
        sitting = store.say(.advance(1, toward: Self.goal), 0, in: sitting)
        #expect(store.sittings.completionRevision == 0)

        sitting = store.say(.advance(1, toward: Self.goal), 0, in: sitting)
        #expect(store.sittings.completionRevision == 1)
        sitting = store.say(.setCompleted(false), 0, in: sitting)
        #expect(store.sittings.completionRevision == 2)

        store.sittings.remove(sitting.id)
        #expect(store.sittings.completionRevision == 3)
    }

    @Test func everyActIsOnDiskAndOnOneRow() throws {
        let (store, context) = try freshStore()
        var sitting = Sitting(saying: Self.practices, in: Self.morning)
        for _ in 1 ... 3 {
            sitting = store.say(.advance(1, toward: Self.goal), 0, in: sitting)
        }

        let reopened = stores(over: context)
        let found = try #require(reopened.sittings.sittings(in: Self.morning).first)
        #expect(found[Self.practices[0].id] == PracticeProgress(count: 3, isCompleted: true))
        #expect(try count(of: PracticeProgressRow.self, in: context) == 1)
    }

    @Test func aPeriodWorkedOutAgainFindsItsSittingAndTheNextDayHasItsOwn() throws {
        let (store, _) = try freshStore()
        let sitting = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: Self.morning)
        )

        #expect(store.sittings.sittings(in: period(of: Self.program, startingAfter: -40 * 60))
            .map(\.id) == [sitting.id])
        #expect(store.sittings.sittings(in: Self.nextMorning).isEmpty)
        #expect(store.sittings.sittings(in: period(of: .shipped(2501))).isEmpty, "another Program took it")
    }

    @Test func aProgramReadAgainKeepsBothSittingsAndTheLaterOneIsShown() throws {
        let (store, _) = try freshStore()
        var first = Sitting(saying: Self.practices, in: Self.morning, at: .now - 600)
        for index in Self.practices.indices {
            first = store.say(.setCompleted(true), index, in: first)
        }
        let again = store.say(.setCompleted(true), 0, in: Sitting(saying: Self.practices, in: Self.morning))

        #expect(store.sittings.sittings(in: Self.morning).map(\.id) == [again.id, first.id])
        #expect(store.sittings.sittings(in: Self.morning).last?.endedAt != nil)
    }

    @Test func theSittingKeepsThePracticesAsTheyStood() throws {
        let (store, _) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let practiceID = try #require(
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: 33, open: false))
        )
        let before = try #require(store.library.ownPrograms.first).practices
        store.sittings.record(
            .advance(33, toward: before[0].goal), on: practiceID, of: before,
            in: Sitting(saying: before, in: period(of: programID))
        )

        try store.edit(programID) {
            ($0.practices[0].selection, $0.practices[0].goal) = (.dhikr(dhikrID: 16), Goal(count: 100, open: false))
        }
        let found = try #require(store.sittings.sittings(in: period(of: programID)).first)
        #expect(found.portion == before)
        #expect(found[practiceID].count == 33)

        try store.edit(programID) { $0.remove(practiceID) }
        #expect(
            store.sittings.sittings(in: period(of: programID)) == [found],
            "editing a Program reached into its past"
        )
    }

    @Test(arguments: [(40, true), (12, false)]) func aNewCountHoldsInThisSittingAndInTheProgram(
        said: Int,
        isReached: Bool
    ) throws {
        let (store, _) = try freshStore()
        let (programID, practices) = try ownProgram(in: store, count: 50)
        let sitting = store.sittings.record(
            .advance(said, toward: practices[0].goal), on: practices[0].id, of: practices,
            in: Sitting(saying: practices, in: period(of: programID))
        )

        let goal = Goal(count: 33, open: false)
        let changed = store.sittings.setCount(goal, of: practices[0], among: practices, in: sitting)

        #expect(changed.counting(practices)[0].goal == goal)
        #expect(changed[practices[0].id] == PracticeProgress(count: said, isCompleted: isReached))
        #expect(store.sittings.sittings(in: period(of: programID)) == [changed])
        #expect(store.library.ownPrograms.first?.practices.first?.goal == goal)
    }

    @Test func oneAlreadyCompleteTakesANewCountFromTheNextSitting() throws {
        let (store, _) = try freshStore()
        let (programID, practices) = try ownProgram(in: store, count: 33)
        let sitting = store.sittings.record(
            .advance(33, toward: practices[0].goal), on: practices[0].id, of: practices,
            in: Sitting(saying: practices, in: period(of: programID))
        )

        let changed = store.sittings.setCount(
            Goal(count: 100, open: false),
            of: practices[0],
            among: practices,
            in: sitting
        )

        #expect(changed == sitting)
        #expect(store.library.ownPrograms.first?.practices.first?.goal?.count == 100)
    }

    @Test func aNewCountBeforeTheFirstTouchKeepsNoSitting() throws {
        let (store, _) = try freshStore()
        let (programID, practices) = try ownProgram(in: store, count: 33)
        let draft = Sitting(saying: practices, in: period(of: programID))
        let changed = store.sittings.setCount(
            Goal(count: 7, open: false),
            of: practices[0],
            among: practices,
            in: draft
        )

        #expect(changed.counting(practices)[0].goal?.count == 7)
        #expect(store.sittings.sittings(in: period(of: programID)).isEmpty)
    }

    private func ownProgram(in store: UserStores, count: Int) throws -> (ContentID, [Practice]) {
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        try #require(store.library.addPractice(
            to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: count, open: false)
        ) != nil)
        return try (programID, #require(store.library.ownPrograms.first).practices)
    }

    // MARK: - Entries

    @Test func twoEntriesOfOneProgramKeepTheirOwnSittings() throws {
        let (store, _) = try freshStore()
        let first = store.myWird.add(Self.program).id
        let second = store.myWird.add(Self.program).id
        let mine = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: period(of: Self.program, entry: first))
        )

        #expect(store.sittings.sittings(in: period(of: Self.program, entry: first)).map(\.id) == [mine.id])
        #expect(store.sittings.sittings(in: period(of: Self.program, entry: second)).isEmpty)
    }

    @Test func whatWasSaidOutsideMyWirdOrFromARemovedEntryIsStillThePrograms() throws {
        let (store, _) = try freshStore()
        let outside = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: Self.morning, at: .now - 600)
        )
        let entry = store.myWird.add(Self.program).id
        #expect(store.sittings.sittings(in: period(of: Self.program, entry: entry)).map(\.id) == [outside.id])

        let inside = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: period(of: Self.program, entry: entry))
        )
        store.myWird.remove(entry)
        #expect(store.sittings.sittings(in: Self.morning).map(\.id) == [inside.id, outside.id])
    }

    @Test func twoEntriesWithNoSetTimeLeaveEachOthersSittingsAlone() throws {
        let (store, _) = try freshStore()
        let periods = [0, 1].map { _ in
            ResetPeriod.untimed(Self.program, entryID: store.myWird.add(Self.program).id)
        }
        let first = store.say(
            .setCompleted(true),
            0,
            in: Sitting(saying: Self.practices, in: periods[0], at: .now - 60)
        )
        let second = store.say(.setCompleted(true), 0, in: Sitting(saying: Self.practices, in: periods[1]))

        #expect(store.sittings.sittings(in: periods[0]) == [first], "the other entry's sitting hid it")
        #expect(store.sittings.sittings(in: periods[1]) == [second])
        #expect(first.endedAt == nil && store.sittings.kept(limit: 2).sittings.allSatisfy { $0.endedAt == nil })
    }

    // MARK: - A Program with no set time

    @Test func anUntimedSittingIsGoneOnWithUntilItIsFinished() throws {
        let (store, _) = try freshStore()
        let untimed = ResetPeriod.untimed(Self.program)
        var sitting = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: untimed, at: .now - 40 * 86400)
        )
        #expect(store.sittings.sittings(in: untimed).map(\.id) == [sitting.id])

        sitting = store.say(.setCompleted(true), 1, in: sitting)
        #expect(sitting.endedAt != nil)
        #expect(store.sittings.sittings(in: untimed).isEmpty, "a finished sitting was offered to continue")
    }

    @Test func startingOverSetsTheUnfinishedOneAsideAtTheFreshOnesFirstAct() throws {
        let (store, _) = try freshStore()
        let untimed = ResetPeriod.untimed(Self.program)
        let left = store.say(
            .setCompleted(true), 0, in: Sitting(saying: Self.practices, in: untimed, at: .now - 3600)
        )
        let draft = Sitting(saying: Self.practices, in: untimed)
        #expect(
            store.sittings.sittings(in: untimed).map(\.id) == [left.id],
            "only opening a fresh one took the place away"
        )

        let fresh = store.say(.setCompleted(true), 0, in: draft)
        #expect(store.sittings.sittings(in: untimed).map(\.id) == [fresh.id])

        let kept = store.sittings.kept(limit: 10, after: nil).sittings
        #expect(kept.map(\.id) == [fresh.id, left.id])
        #expect(kept.last?.endedAt != nil && kept.last?[Self.practices[0].id].isCompleted == true)
    }

    @Test func aFreshUntimedSittingLeavesTheFinishedOnesAsTheyEnded() throws {
        let (store, _) = try freshStore()
        let untimed = ResetPeriod.untimed(Self.program)
        var finished = Sitting(saying: Self.practices, in: untimed, at: .now - 600)
        for index in Self.practices.indices {
            finished = store.say(.setCompleted(true), index, in: finished)
        }
        let endedAt = try #require(finished.endedAt)

        let fresh = store.say(.setCompleted(true), 0, in: Sitting(saying: Self.practices, in: untimed))

        let kept = store.sittings.kept(limit: 10, after: nil).sittings
        #expect(kept.map(\.id) == [fresh.id, finished.id])
        #expect(kept.last?.endedAt == endedAt)
    }

    // MARK: - A reading in shares

    @Test func aReadingInSharesKeepsItsPlaceAndItsLinesAndIsOfferedToTheNextPeriod() throws {
        let (store, context) = try freshStore()
        let range = SharedRange(amount: 3, ayat: (2001 ... 2010).map { .init(id: $0, unit: $0) })
        let reading = [Practice(
            id: .shipped(1), selection: .quranSurah(surahID: 2), goal: nil, share: Share(amount: 3, unit: .ayat),
            proof: []
        )]
        store.sittings.record(
            .read(through: 2003, range: range, opening: Self.morning.startAt), on: .shipped(1), of: reading,
            in: Sitting(saying: reading, in: Self.morning)
        )

        let reopened = stores(over: context)
        let found = try #require(reopened.sittings.sittings(in: Self.morning).first)
        #expect(found[.shipped(1)].place == 2003)
        #expect(found[.shipped(1)].openings.map(\.isRead) == [true])
        #expect(found.portion == reading)
        #expect(reopened.sittings.unfinishedReading(before: Self.nextMorning)?.id == found.id)
        #expect(
            reopened.sittings.unfinishedReading(before: Self.morning) == nil,
            "a period was offered its own sitting"
        )
        #expect(
            reopened.sittings.unfinishedReading(before: period(of: Self.program, startingAfter: 40 * 60)) == nil,
            "after a travel the same period starts later, and was offered its own sitting as the last one's"
        )

        store.sittings.record(
            .read(through: 2010, range: range, opening: Self.morning.startAt), on: .shipped(1), of: reading, in: found
        )
        #expect(
            store.sittings.unfinishedReading(before: Self.nextMorning) == nil,
            "a finished reading was offered to go on"
        )
    }

    // MARK: - Fixtures

    private static let program = ContentID.shipped(2701)
    private static let goal = Goal(count: 3, open: false)

    static let practices = (1 ... 2).map {
        Practice(id: .shipped($0), selection: .dhikr(dhikrID: $0), goal: goal, proof: [])
    }

    private static let morning = period(of: program)
    private static let nextMorning = period(of: program, startingAfter: 86400)
}

private extension UserStores {
    func say(_ act: SittingAct, _ index: Int, in sitting: Sitting) -> Sitting {
        sittings.record(act, on: sitting.portion[index].id, of: sitting.portion, in: sitting)
    }
}
