import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// What saving a draft keeps, and that nothing is kept before.
@MainActor
struct DraftStoreTests {
    private let log = LogBook()
    private let store: UserStores
    private let context: ModelContext

    init() throws {
        (store, context) = try freshStore(logger: log)
    }

    private var library: LibraryStore { store.library }

    private static let photo = ProgramPhoto(data: Data([1]), crop: CGRect(x: 0, y: 0, width: 1, height: 1))

    private static func text(_ id: Int) -> Practice {
        Practice(id: .own(UUID()), selection: .dhikr(dhikrID: id), goal: nil, proof: [])
    }

    private func save(_ draft: ProgramDraft) -> ContentID? {
        library.save(draft, firstCollectionNamed: "My Programs")
    }

    private func program(in collection: ContentID) throws -> Program {
        let draft = ProgramDraft(in: collection, holding: [1, 2, 3].map(Self.text))
        let id = try #require(save(draft))
        return try #require(library.ownPrograms.first { $0.id == id })
    }

    // MARK: - New

    @Test func aNewProgramIsKeptWithItsFirstCollectionAndItsPlaceInMyWird() throws {
        var draft = ProgramDraft(in: nil, holding: [Self.text(1), Self.text(2)])
        (draft.name, draft.summary, draft.picture, draft.photo) = (" Friday ", "Before noon", "photo", Self.photo)
        #expect(library.ownCollections.isEmpty && library.ownPrograms.isEmpty, "a draft is not kept")

        #expect(save(draft) == draft.id)
        let kept = try #require(library.ownPrograms.first)
        #expect(library.ownCollections.map(\.name) == ["My Programs"])
        #expect(kept.id == draft.id && kept.name == "Friday" && kept.summary == "Before noon")
        #expect(kept.schedule == .fajrToIsha && kept.practices == draft.practices)
        #expect(store.myWird.entries.map(\.programID) == [draft.id])
        #expect(library.chosenPictures == [draft.id: "photo"] && library.photos == [draft.id: Self.photo])
    }

    @Test func aReaderWithACollectionGetsNoOther() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        #expect(save(ProgramDraft(in: nil, holding: [Self.text(1)])) != nil)
        #expect(library.ownCollections.map(\.id) == [mine] && library.ownPrograms(in: mine).count == 1)
    }

    @Test func whatCannotStandTogetherIsNotKeptAndMakesNoCollection() {
        var draft = ProgramDraft(in: nil, holding: [Self.text(1)])
        draft.schedule = .fajrToIsha.resetting(.never)
        #expect(save(draft) == nil)
        #expect(library.ownCollections.isEmpty && library.ownPrograms.isEmpty)
    }

    // MARK: - One save

    @Test func tenPracticesAreReadAndSavedAsOftenAsOne() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let reads = [1, 10].map { count in
            let before = log.debugs.count
            #expect(save(ProgramDraft(in: mine, holding: (1 ... count).map(Self.text))) != nil)
            return log.debugs.count - before
        }
        #expect(reads[0] == reads[1], "\(log.debugs.suffix(reads[1]))")
    }

    @Test func savingWhatDidNotChangeWritesNoPractice() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let program = try program(in: mine)
        let before = try context.fetch(FetchDescriptor<CustomPractice>()).map(\.updatedAt)
        try store.edit(program.id) { $0.summary = "Another line" }
        #expect(try context.fetch(FetchDescriptor<CustomPractice>()).map(\.updatedAt) == before)
    }

    // MARK: - Changed

    @Test func practicesAreAddedChangedRemovedAndPutInOrderAtOnce() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let program = try program(in: mine), added = Self.text(9)
        try store.edit(program.id) { draft in
            draft.remove(program.practices[1].id)
            draft.practices[0].goal = Goal(count: 33, open: false)
            draft.practices.insert(added, at: 0)
            draft.practices.swapAt(1, 2)
        }
        let kept = try #require(library.ownPrograms.first)
        #expect(kept.practices.map(\.id) == [added.id, program.practices[2].id, program.practices[0].id])
        #expect(kept.practices.last?.goal == Goal(count: 33, open: false))
    }

    @Test func aPracticeThatCannotBeReadStaysWhereItIs() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let program = try program(in: mine)
        let row = try #require(try context.fetch(FetchDescriptor<CustomPractice>()).first { $0.position == 1 })
        row.selectionJSON = #"{"from":"a later build"}"#
        store.database.save()

        try store.edit(program.id) { $0.practices.reverse() }
        let rows = try context.fetch(FetchDescriptor(sortBy: [SortDescriptor(\CustomPractice.position)]))
        #expect(rows.map(\.contentID) == [2, 1, 0].map { program.practices[$0].id })
    }

    @Test func theProgramGoesInAndOutOfMyWirdWithTheDraft() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let program = try program(in: mine)
        let entry = try #require(store.myWird.entries.first)
        #expect(entry.reminder == Reminder(first: 0), "with a set time it starts on")
        store.myWird.setReminder(Reminder(first: -10), for: entry.id)
        try store.edit(program.id) { $0.name = "Named" }
        #expect(store.myWird.entries.map(\.reminder) == [Reminder(first: -10)], "a change leaves its reminder")
        try store.edit(program.id) { $0.isInMyWird = false }
        #expect(store.myWird.entries.isEmpty)
        try store.edit(program.id) {
            $0.isInMyWird = true
            $0.isTimed = false
        }
        #expect(store.myWird.entries.map(\.programID) == [program.id])
        #expect(store.myWird.entries.first?.reminder == nil, "with none there is nothing to remind of")
    }

    // MARK: - Copied

    @Test func aCopyOfTheReadersOwnStandsBesideItWithItsPicture() throws {
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        library.createCollection(name: "Later", summary: nil)
        let original = try program(in: mine)
        library.keepPhoto(Self.photo, for: original.id)
        let entries = store.myWird.entries

        let copy = library.draft(copying: original, named: "Mine")
        #expect(copy.name.isEmpty, "a Program that goes by its words has a copy that does too")
        #expect(save(copy) == copy.id)
        let kept = try #require(library.ownPrograms(in: mine).last)
        #expect(kept.id == copy.id && kept.sourceID == nil)
        #expect(kept.practices.map(\.selection) == original.practices.map(\.selection))
        #expect(Set(kept.practices.map(\.id)).isDisjoint(with: original.practices.map(\.id)))
        #expect(library.photos[copy.id] == Self.photo)
        #expect(store.myWird.entries == entries, "the original keeps its place in My Wird")
    }

    @Test func aCopyOfAShippedProgramTakesItsPlaceInMyWirdAsItIsSaved() throws {
        let shipped = Program(
            id: .shipped(2701), position: 0, name: "Morning", arabicName: nil, schedule: dailyFixture,
            practices: [Practice(id: .shipped(1), selection: .dhikr(dhikrID: 1), goal: nil, proof: [7])]
        )
        let entry = store.myWird.add(shipped.id, reminder: Reminder(first: -10))
        let copy = library.draft(copying: shipped, named: "Morning")
        #expect(copy.collectionID == nil && store.myWird.entries == [entry])

        _ = save(copy)
        let kept = try #require(library.ownPrograms.first)
        #expect(kept.sourceID == shipped.id && kept.practices.allSatisfy(\.proof.isEmpty))
        #expect(store.myWird.entries.map(\.id) == [entry.id])
        #expect(store.myWird.entries.first?.programID == copy.id)
        #expect(store.myWird.entries.first?.reminder == Reminder(first: -10))
    }

    // MARK: - The name it goes by

    @Test func aProgramWithNoNameGoesByItsFirstPracticeAndOneNamedByAnOlderVersionKeepsItsName() throws {
        library.nameUnnamed { practice in (practice.map { "\($0.selection)" } ?? "Untitled", false) }
        let mine = try #require(library.createCollection(name: "Mine", summary: nil))
        let old = try #require(library.addProgram(to: mine, name: "The words of that day", schedule: nil))
        library.addPractice(to: old, selection: .dhikr(dhikrID: 5), goal: nil)
        let program = try program(in: mine)
        #expect(program.name == "dhikr(dhikrID: 1)" && !program.isNamed)

        try store.edit(program.id) { $0.practices.reverse() }
        #expect(library.ownPrograms.map(\.name) == ["The words of that day", "dhikr(dhikrID: 3)"])
        #expect(library.ownPrograms.map(\.isNamed) == [true, false])
        #expect(try context.fetch(FetchDescriptor<CustomProgram>()).contains { $0.name.isEmpty })

        try store.edit(program.id) { $0.name = "Typed" }
        #expect(library.ownPrograms.last?.name == "Typed" && library.ownPrograms.last?.isNamed == true)
        try store.edit(program.id) { draft in
            draft.name = " "
            draft.practices = []
        }
        #expect(library.ownPrograms.last?.name == "Untitled")
    }

    @Test func aNoteWrittenAgainGivesItsProgramTheNewWords() throws {
        library.nameUnnamed { practice in
            guard case let .note(id) = practice?.selection else { return ("", false) }
            return (store.notes.note(id: id)?.title ?? "", false)
        }
        let set = store.notes.createSet(name: "Set")
        let note = try #require(store.notes.create(in: set, title: "Before", body: "", firstSetNamed: ""))
        save(ProgramDraft(in: nil, holding: [
            Practice(id: .own(UUID()), selection: .note(noteID: note), goal: nil, proof: []),
        ]))
        #expect(library.ownPrograms.map(\.name) == ["Before"])
        store.notes.update(note, title: "After", body: "")
        #expect(library.ownPrograms.map(\.name) == ["After"])
    }
}
