import Foundation
import Testing
@testable import Wird
import WirdDomain

struct NotesArrangementTests {
    private let first = UUID(), second = UUID(), one = UUID(), two = UUID(), three = UUID()

    private var rows: [NotesRow.Placed] { [.set(first), .note(one), .note(two), .set(second), .note(three)] }

    private func arranged(from start: Int, to end: Int) -> [[UUID]]? {
        NotesRow.arranged(rows, from: start, to: end).map { $0.map { [$0.set] + $0.notes } }
    }

    @Test func aNoteDroppedUnderAnotherSetMovesIntoIt() {
        #expect(arranged(from: 1, to: 5) == [[first, two], [second, three, one]])
    }

    @Test func aSetMovesWithItsNotesAndLandsAfterABlockNotInsideIt() {
        #expect(arranged(from: 3, to: 1) == [[second, three], [first, one, two]])
        #expect(
            arranged(from: 0, to: 4) == [[second, three], [first, one, two]],
            "the Set landed inside another Set's Notes"
        )
    }

    @Test func aDropThatWouldLeaveANoteAboveEverySetOrChangesNothingIsRefused() {
        #expect(arranged(from: 1, to: 0) == nil)
        #expect(arranged(from: 0, to: 2) == nil)
    }

    // MARK: - What stands in the list

    private let friday = NoteSet(id: UUID(), name: "Friday", position: 0)
    private let empty = NoteSet(id: UUID(), name: "Empty", position: 1)
    private let rain = NoteText(id: UUID(), title: "Rain", body: "Ask for rain. Then give thanks.")
    private let thanks = NoteText(id: UUID(), title: "", body: "Give thanks")

    @Test func eachSetEndsWithNewNoteAndAnEmptyOneSaysSo() {
        let sets = [(set: friday, notes: [rain, thanks]), (set: empty, notes: [])]

        #expect(NotesRow.all(sets, isEditing: false) == [
            .set(friday), .note(rain), .note(thanks), .add(friday), .set(empty), .empty(empty), .add(empty),
        ])
        #expect(NotesRow.all(sets, isEditing: true) == [.set(friday), .note(rain), .note(thanks), .set(empty)])
    }

    @Test func aSearchKeepsTheSetsThatHoldItAndCountsTheirNotes() {
        let sets = [(set: empty, notes: []), (set: friday, notes: [rain, thanks])]

        #expect(NotesRow.found("rain", in: sets) == [.total(1), .found(friday, 1), .hit(rain)])
        #expect(NotesRow.found("thanks", in: sets) == [.total(2), .found(friday, 2), .hit(rain), .hit(thanks)])
        #expect(NotesRow.found("sleep", in: sets).isEmpty)
    }

    @Test func aFoundNoteIsShownFromTheSentenceThatHoldsTheWord() {
        #expect(SearchText.fromSentence(of: rain.body, holding: "thanks") == "Then give thanks.")
        #expect(SearchText.fromSentence(of: rain.body, holding: "sleep") == rain.body)
    }
}
