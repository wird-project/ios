import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct NotesStoreTests {

    // MARK: - What a Note is

    @Test func aTitleOnlyNoteKeepsItsEmptyBody() throws {
        let (store, _) = try freshStore()
        let set = store.notes.createSet(name: "First")

        let id = try #require(store.notes.create(in: set, title: "Ayat al-Kursi, by heart", body: ""))
        let note = try #require(try store.notes.note(id: id))

        #expect(note.title == "Ayat al-Kursi, by heart")
        #expect(
            note.body.isEmpty,
            "a body the reader left empty came back as \"\(note.body)\" — a title-only Note is the ordinary short case"
        )
    }

    @Test func aNoteWithNoSetIsNeverWritten() throws {
        let (store, context) = try freshStore()

        #expect(
            store.notes.create(in: UUID(), title: "Nowhere", body: "") == nil,
            "a Note was written into a Set that does not exist, so membership is not one-to-one after all"
        )
        #expect(try count(of: NoteRow.self, in: context) == 0)
    }

    // MARK: - Membership is one-to-one

    @Test func aMoveReassignsRatherThanCopies() throws {
        let (store, _) = try freshStore()
        let first = store.notes.createSet(name: "First")
        let second = store.notes.createSet(name: "Second")
        let id = try #require(store.notes.create(in: first, title: "Travelling", body: ""))

        store.notes.move(id, toSet: second)

        #expect(store.notes.notes(in: first).isEmpty, "the Note stayed in the Set it left, so a move copied it")
        #expect(store.notes.notes(in: second).map(\.id) == [id])
    }

    @Test func aMoveToASetThatDoesNotExistLeavesTheNoteWhereItIs() throws {
        let (store, _) = try freshStore()
        let set = store.notes.createSet(name: "Only")
        let id = try #require(store.notes.create(in: set, title: "Staying", body: ""))

        store.notes.move(id, toSet: UUID())

        #expect(store.notes.notes(in: set).map(\.id) == [id])
    }

    // MARK: - The reader's order

    @Test func aNewNoteAndAMovedNoteGoToTheTopOfTheirSet() throws {
        let (store, _) = try freshStore()
        let first = store.notes.createSet(name: "First")
        let second = store.notes.createSet(name: "Second")
        let older = try #require(store.notes.create(in: first, title: "Older", body: ""))
        let newer = try #require(store.notes.create(in: first, title: "Newer", body: ""))
        let moved = try #require(store.notes.create(in: second, title: "Moved", body: ""))

        #expect(
            store.notes.notes(in: first).map(\.id) == [newer, older],
            "a new Note went under the ones already written"
        )

        store.notes.move(moved, toSet: first)

        #expect(store.notes.notes(in: first).map(\.id) == [moved, newer, older])
    }

    @Test func anArrangementReordersSetsAndCarriesANoteAcrossSets() throws {
        let (store, _) = try freshStore()
        let first = store.notes.createSet(name: "First")
        let second = store.notes.createSet(name: "Second")
        let one = try #require(store.notes.create(in: first, title: "A", body: ""))
        let two = try #require(store.notes.create(in: first, title: "B", body: ""))
        let three = try #require(store.notes.create(in: second, title: "C", body: ""))

        store.notes.arrange([(second, [three, one]), (first, [two])])

        #expect(store.notes.sets.map(\.id) == [second, first])
        #expect(
            store.notes.notes(in: second).map(\.id) == [three, one],
            "the Note dragged under another Set stayed where it was"
        )
        #expect(store.notes.notes(in: first).map(\.id) == [two])
    }

    // MARK: - Deleting a Note takes the Practices reading it

    @Test func aDeletedNoteTakesEveryPracticeReadingItAndLeavesTheRestStanding() throws {
        let (store, context) = try freshStore()
        let set = store.notes.createSet(name: "First")
        let doomed = try #require(store.notes.create(in: set, title: "Referenced twice", body: ""))
        let spared = try #require(store.notes.create(in: set, title: "Referenced once", body: ""))

        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let first = try #require(store.library.addProgram(to: collection, name: "Morning", schedule: dailyFixture))
        let second = try #require(store.library.addProgram(to: collection, name: "Evening", schedule: dailyFixture))
        store.library.addPractice(to: first, selection: .note(noteID: doomed), goal: nil)
        store.library.addPractice(to: second, selection: .note(noteID: doomed), goal: nil)
        store.library.addPractice(to: second, selection: .note(noteID: spared), goal: nil)
        store.library.addPractice(to: second, selection: .dhikr(dhikrID: 15), goal: nil)

        store.notes.delete(doomed)

        #expect(try store.notes.note(id: doomed) == nil)
        #expect(
            store.library.ownPrograms(in: collection).flatMap(\.practices).count == 2,
            """
            \(store.library.ownPrograms(in: collection).flatMap(\.practices).count) Practices survived rather than 2 — \
            a Practice whose only content was a deleted Note reads nothing, and one that never named it \
            must not be taken with it
            """
        )
        #expect(try count(of: CustomPractice.self, in: context) == 2)
        #expect(try store.notes.note(id: spared) != nil, "an unrelated Note was destroyed alongside the one deleted")
    }

    // MARK: - Deleting a Set takes the Notes inside it

    @Test func aDeletedSetTakesItsNotesAndTheirPracticesAndLeavesEveryOtherSetStanding() throws {
        let (store, context) = try freshStore()
        let doomed = store.notes.createSet(name: "Ramadan")
        let spared = store.notes.createSet(name: "Every day")
        let first = try #require(store.notes.create(in: doomed, title: "After Fajr", body: ""))
        let second = try #require(store.notes.create(in: doomed, title: "After Maghrib", body: ""))
        let elsewhere = try #require(store.notes.create(in: spared, title: "Untouched", body: ""))

        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let program = try #require(store.library.addProgram(to: collection, name: "Morning", schedule: dailyFixture))
        store.library.addPractice(to: program, selection: .note(noteID: first), goal: nil)
        store.library.addPractice(to: program, selection: .note(noteID: second), goal: nil)
        store.library.addPractice(to: program, selection: .note(noteID: elsewhere), goal: nil)
        store.library.addPractice(to: program, selection: .dhikr(dhikrID: 15), goal: nil)

        store.notes.deleteSet(doomed)

        #expect(
            store.notes.sets.map(\.id) == [spared],
            "the reader deleted one Set and \(store.notes.sets.count) were left — a Set they never pressed went with it"
        )
        #expect(
            store.notes.notes(in: spared).map(\.id) == [elsewhere],
            "a Note living in another Set was destroyed alongside the Set deleted"
        )
        #expect(try count(of: NoteRow.self, in: context) == 1)

        let survivors = try count(of: CustomPractice.self, in: context)
        #expect(
            survivors == 2,
            """
            \(survivors) Practices survived rather than 2 — a Practice reading a Note the Set held must go \
            with it, and one reading anything else must stay
            """
        )
        #expect(
            try count(of: CustomProgram.self, in: context) == 1,
            "a Program went with the Set, so deleting Notes reached the reader's Wird itself"
        )
    }

    @Test func aSetHoldingNoNotesDeletesCleanlyAndReportsNothingToTakeWithIt() throws {
        let (store, context) = try freshStore()
        let empty = store.notes.createSet(name: "Nothing written yet")

        let reach = store.notes.deletionReach(ofSet: empty)

        #expect(
            reach == NoteSetReach(notes: 0, practices: 0),
            """
            an empty Set claimed \(reach.notes) Notes and \(reach.practices) Practices, so the reader would \
            be warned of a loss that does not exist
            """
        )

        store.notes.deleteSet(empty)

        #expect(store.notes.sets.isEmpty, "the Set survived the press that deleted it")
        #expect(try count(of: NoteSetRow.self, in: context) == 0)
    }

    @Test func theReachStatedBeforeTheDeleteIsExactlyWhatTheDeleteDestroys() throws {
        let (store, context) = try freshStore()
        let doomed = store.notes.createSet(name: "Ramadan")
        let spared = store.notes.createSet(name: "Every day")
        let first = try #require(store.notes.create(in: doomed, title: "After Fajr", body: ""))
        let second = try #require(store.notes.create(in: doomed, title: "After Maghrib", body: ""))
        let elsewhere = try #require(store.notes.create(in: spared, title: "Untouched", body: ""))

        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let morning = try #require(store.library.addProgram(to: collection, name: "Morning", schedule: dailyFixture))
        let evening = try #require(store.library.addProgram(to: collection, name: "Evening", schedule: dailyFixture))
        store.library.addPractice(to: morning, selection: .note(noteID: first), goal: nil)
        store.library.addPractice(to: evening, selection: .note(noteID: first), goal: nil)
        store.library.addPractice(to: evening, selection: .note(noteID: second), goal: nil)
        store.library.addPractice(to: evening, selection: .note(noteID: elsewhere), goal: nil)
        store.library.addPractice(to: morning, selection: .dhikr(dhikrID: 15), goal: nil)

        let reach = store.notes.deletionReach(ofSet: doomed)

        #expect(
            reach == NoteSetReach(notes: 2, practices: 3),
            """
            the reach read \(reach.notes) Notes and \(reach.practices) Practices — it must count every Practice \
            reading one of the Set's Notes, across Programs the reader never opened, and nothing else
            """
        )

        let notesBefore = try count(of: NoteRow.self, in: context)
        let practicesBefore = try count(of: CustomPractice.self, in: context)

        store.notes.deleteSet(doomed)

        let destroyed = try NoteSetReach(
            notes: notesBefore - count(of: NoteRow.self, in: context),
            practices: practicesBefore - count(of: CustomPractice.self, in: context)
        )
        #expect(
            destroyed == reach,
            """
            the confirmation would have named \(reach.notes) Notes and \(reach.practices) Practices, and the \
            press then destroyed \(destroyed.notes) and \(destroyed.practices) — the reader agreed to a loss \
            that was not the one they took
            """
        )
    }

    @Test func deletingASetThatDoesNotExistChangesNothing() throws {
        let (store, context) = try freshStore()
        let set = store.notes.createSet(name: "Only")
        let note = try #require(store.notes.create(in: set, title: "Kept", body: ""))
        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let program = try #require(store.library.addProgram(to: collection, name: "Morning", schedule: dailyFixture))
        store.library.addPractice(to: program, selection: .note(noteID: note), goal: nil)

        store.notes.deleteSet(UUID())

        #expect(store.notes.sets.map(\.id) == [set], "a Set id nothing matched still took a Set with it")
        #expect(try count(of: NoteRow.self, in: context) == 1)
        #expect(
            try count(of: CustomPractice.self, in: context) == 1,
            "a Set id nothing matched still destroyed a Practice the reader was never warned about"
        )
    }
}
