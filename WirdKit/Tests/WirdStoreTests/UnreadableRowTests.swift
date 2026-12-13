import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// A row can hold what this build cannot read, once another build has changed a stored type. It is kept as it is, for a
/// build that can, and the log says so.
@MainActor
struct UnreadableRowTests {
    private static let unreadable = #"{"from":"a later build"}"#
    private static let range = SharedRange(amount: 2, ayat: (1 ... 6).map { SharedRange.Ayah(id: $0, unit: $0) })

    private let logs = LogBook()
    private let store: UserStores
    private let context: ModelContext

    init() throws {
        (store, context) = try freshStore(logger: logs)
    }

    @Test func aProgramWhoseScheduleCannotBeReadIsLeftOutAndKept() throws {
        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let lost = try #require(store.library.addProgram(to: collection, name: "Lost", schedule: dailyFixture))
        let other = try #require(store.library.addProgram(to: collection, name: "Other", schedule: nil))
        let row = try #require(try rows(CustomProgram.self).first { $0.contentID == lost })
        row.scheduleJSON = Self.unreadable
        store.database.save()

        #expect(store.library.ownPrograms.map(\.id) == [other])
        #expect(row.scheduleJSON == Self.unreadable)
        #expect(logs.errors.count == 1)
    }

    @Test func aPracticeWhoseSelectionCannotBeReadIsLeftOutOfItsProgramAndKept() throws {
        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let program = try #require(store.library.addProgram(to: collection, name: "Evening", schedule: nil))
        store.library.addPractice(to: program, selection: .dhikr(dhikrID: 1), goal: nil)
        let other = try #require(store.library.addPractice(to: program, selection: .dhikr(dhikrID: 2), goal: nil))
        let row = try #require(try rows(CustomPractice.self).first { $0.contentID != other })
        row.selectionJSON = Self.unreadable
        store.database.save()

        #expect(store.library.ownPrograms.first?.practices.map(\.id) == [other])
        #expect(row.selectionJSON == Self.unreadable)
        #expect(logs.errors.count == 1)
    }

    @Test func anEntryWhoseReminderCannotBeReadStaysInMyWirdWithNone() throws {
        let entry = store.myWird.add(.shipped(2701))
        store.myWird.setTime(morningHours, for: entry.id)
        let row = try #require(try rows(EntryRow.self).first)
        row.reminderJSON = Self.unreadable
        store.database.save()

        #expect(store.myWird.entries.map(\.time) == [morningHours])
        #expect(store.myWird.entries.map(\.reminder) == [nil])
        #expect(row.reminderJSON == Self.unreadable)
        #expect(logs.errors.count == 1)
    }

    @Test func aRowThatNamesNoProgramIsLeftOutAndKept() throws {
        store.myWird.add(.shipped(2701))
        store.library.choosePicture("night", for: .shipped(2701))
        try rows(EntryRow.self).first?.programCode = "later.1"
        try rows(ChosenPictureRow.self).first?.programCode = "later.1"
        store.database.save()

        #expect(store.myWird.entries.isEmpty)
        #expect(store.library.chosenPictures.isEmpty)
        #expect(try rows(EntryRow.self).count == 1)
        #expect(try rows(ChosenPictureRow.self).count == 1)
        #expect(logs.errors.count == 2)
    }

    @Test func openingsThatCannotBeReadAreNotWrittenOver() throws {
        let reading = Practice(
            id: .shipped(1), selection: .quranJuz(juzID: 1), goal: nil, share: Share(amount: 2, unit: .ayat), proof: []
        )
        let sitting = store.sittings.record(
            .read(through: 2, range: Self.range, opening: nil), on: reading.id, of: [reading],
            in: Sitting(saying: [reading], in: period(of: .shipped(2701)))
        )
        let row = try #require(try rows(PracticeProgressRow.self).first)
        row.openingsJSON = Self.unreadable
        store.database.save()

        let later = store.sittings.record(
            .read(through: 4, range: Self.range, opening: nil), on: reading.id, of: [reading], in: sitting
        )
        store.sittings.removeOpening(at: .now, from: sitting.id)

        #expect(later[reading.id].place == 4)
        #expect(row.placeAyahID == 4, "the place still moves")
        #expect(row.openingsJSON == Self.unreadable)
        #expect(!logs.errors.isEmpty)
    }

    @Test func aSittingsPracticesThatCannotBeReadAreNotWrittenOver() throws {
        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let program = try #require(store.library.addProgram(to: collection, name: "Evening", schedule: nil))
        store.library.addPractice(to: program, selection: .dhikr(dhikrID: 1), goal: Goal(count: 33, open: false))
        let practices = try #require(store.library.ownPrograms.first?.practices)
        let sitting = store.sittings.record(
            .advance(1, toward: practices[0].goal), on: practices[0].id, of: practices,
            in: Sitting(saying: practices, in: period(of: program))
        )
        let row = try #require(try rows(RecitationRow.self).first)
        row.portionJSON = Self.unreadable
        store.database.save()

        _ = store.sittings.setCount(Goal(count: 10, open: false), of: practices[0], among: practices, in: sitting)

        #expect(row.portionJSON == Self.unreadable)
        #expect(!logs.errors.isEmpty)
    }

    @Test func theLogNeverHoldsTheReadersWords() throws {
        store.myWird.add(.shipped(2701))
        try rows(EntryRow.self).first?.reminderJSON = #"{"words":"my own words","isQuiet":"my own words"}"#
        store.database.save()
        try rows(EntryRow.self).first?.reminderJSON = #"{"words":"my own words"#
        store.database.save()

        #expect(logs.errors.count == 2)
        #expect(logs.errors.allSatisfy { !$0.contains("my own words") })
    }

    private func rows<Row: PersistentModel>(_: Row.Type) throws -> [Row] {
        try context.fetch(FetchDescriptor<Row>())
    }
}
