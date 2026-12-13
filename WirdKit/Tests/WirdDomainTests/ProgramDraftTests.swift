import Foundation
import Testing
import WirdDomain

/// A Program while it is made, copied or changed.
struct ProgramDraftTests {
    private static func text(_ id: Int, share: Share? = nil) -> Practice {
        Practice(id: .own(UUID()), selection: .dhikr(dhikrID: id), goal: nil, share: share, proof: [id])
    }

    private static let shipped = Program(
        id: .shipped(2701), position: 4, name: "Morning", arabicName: "—", schedule: .fajrToIsha,
        practices: [text(1), text(2)]
    )

    @Test func aNewOneIsSavedWithItsFirstPractice() {
        var draft = ProgramDraft(in: nil)
        let opened = draft
        #expect(draft.isInMyWird && draft.schedule == .fajrToIsha)
        draft.name = "Typed"
        #expect(!draft.canBeSaved(since: opened))
        draft.practices.append(Self.text(1))
        #expect(draft.canBeSaved(since: opened))
    }

    @Test func aCopyIsSavedAsItIsAndAKeptOneOnlyWhereItChanged() {
        let copy = ProgramDraft(copying: Self.shipped, named: "Morning", in: nil, isInMyWird: false)
        #expect(copy.canBeSaved(since: copy))
        var kept = ProgramDraft(changing: copy.program, in: nil, isInMyWird: false)
        let opened = kept
        #expect(!kept.canBeSaved(since: opened))
        kept.summary = "A line"
        #expect(kept.canBeSaved(since: opened))
        kept.summary = ""
        #expect(!kept.canBeSaved(since: opened), "what was put back is no change")
    }

    @Test func aCopyHasPracticesOfItsOwnWithNoProofAndTakesAShippedOnesPlace() {
        let copy = ProgramDraft(copying: Self.shipped, named: "Morning", in: nil, isInMyWird: true)
        #expect(copy.practices.map(\.selection) == Self.shipped.practices.map(\.selection))
        #expect(copy.practices.allSatisfy { $0.id.ownID != nil && $0.proof.isEmpty })
        #expect(copy.sourceID == Self.shipped.id && copy.programInMyWird == Self.shipped.id)
        let again = ProgramDraft(copying: copy.program, named: "Morning", in: nil, isInMyWird: true)
        #expect(again.sourceID == nil && again.programInMyWird == again.id)
        let changed = ProgramDraft(changing: copy.program, in: nil, isInMyWird: true)
        #expect(changed.sourceID == Self.shipped.id && changed.programInMyWird == copy.id)
    }

    @Test func blanksAreNoName() {
        var draft = ProgramDraft(in: nil)
        (draft.name, draft.summary) = (" \n", "  A line ")
        #expect(draft.keptName == nil && draft.keptSummary == "A line" && draft.program.name == nil)
    }

    @Test func theNameItGoesByIsNotTypedInTheField() {
        let unnamed = ProgramDraft(in: nil, holding: [Self.text(1)]).program.unnamed(goingBy: ("Its words", false))
        #expect(unnamed.name == "Its words")
        #expect(ProgramDraft(changing: unnamed, in: nil, isInMyWird: true).name.isEmpty)
        let arabic = unnamed.unnamed(goingBy: ("—", true))
        #expect(arabic.name == nil && arabic.display(arabicUI: false)?.isArabic == true)
    }

    @Test func setTimesComeBackAsTheyBeginAndAReadingInSharesNeverStartsOver() {
        var draft = ProgramDraft(in: nil, holding: [Self.text(1)])
        draft.isTimed = false
        #expect(draft.schedule == nil)
        draft.isTimed = true
        #expect(draft.schedule == .fajrToIsha)
        let shares = ProgramDraft(
            in: nil, holding: [Self.text(1, share: Share(amount: 1, unit: .juz))], isReading: true
        )
        #expect(shares.schedule?.resets == .never)
    }

    @Test func removingOneGivesTheNearest() {
        var draft = ProgramDraft(in: nil, holding: [1, 2, 3].map { Self.text($0) })
        let ids = draft.practices.map(\.id)
        #expect(draft.remove(ids[1]) == ids[2])
        #expect(draft.remove(ids[2]) == ids[0])
        #expect(draft.remove(ids[0]) == nil && draft.practices.isEmpty)
    }
}
