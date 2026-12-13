import Foundation
import Testing
@testable import WirdDomain

struct CountingTests {
    private func practice(_ id: Int, _ goal: Goal?) -> Practice {
        Practice(id: .shipped(id), selection: .dhikr(dhikrID: id), goal: goal, proof: [])
    }

    private func touched(_ practice: Practice, times: Int) -> PracticeProgress {
        (0 ..< times).reduce(.unbegun) { progress, _ in
            practice.touch(after: progress).map { progress.applying($0, at: .distantPast) } ?? progress
        }
    }

    @Test func aCountStopsAtItsNumber() {
        let thirtyThree = practice(1, Goal(count: 33, open: false))
        #expect(touched(thirtyThree, times: 32).isCompleted == false)
        #expect(touched(thirtyThree, times: 36) == PracticeProgress(count: 33, isCompleted: true))
    }

    @Test func anOpenGoalGoesOnPastItsNumberAndNeverMovesOn() {
        let open = practice(1, Goal(count: 33, open: true))
        #expect(touched(open, times: 40) == PracticeProgress(count: 40, isCompleted: true))
        #expect(!open.counting.stops)
        #expect(!practice(1, Goal(count: 1, open: true)).counting.stops)
    }

    @Test func aCountWithNoNumberNeverFillsBeforeItsFirstTouchAndNeverStops() {
        let kept = practice(1, .counted)
        #expect(kept.fraction(of: .unbegun) == 0)
        #expect(touched(kept, times: 47) == PracticeProgress(count: 47, isCompleted: true))
        #expect(!kept.counting.stops)
    }

    @Test(arguments: [nil, Goal(count: 1, open: false)]) func oneSaidOnceIsMarkedByATouchAndStaysMarked(goal: Goal?) {
        #expect(touched(practice(1, goal), times: 3) == PracticeProgress(count: 0, isCompleted: true))
    }

    @Test func theSittingGoesOnWithTheNextOneNotCompleteAndNeverBack() {
        let practices = (1 ... 4).map { practice($0, nil) }
        var sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        sitting.apply(.setCompleted(true), to: .shipped(2), over: practices)
        sitting.apply(.setCompleted(true), to: .shipped(3), over: practices)

        #expect(sitting.nextIndex(after: 1, over: practices) == 3)
        #expect(sitting.nextIndex(after: 3, over: practices) == nil)
    }

    @Test func aTouchOnACompleteOneGoesToTheNextLeftThenOneByOneToTheEnd() {
        let practices = (1 ... 4).map { practice($0, nil) }
        var sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        for id in 1 ... 3 {
            sitting.apply(.setCompleted(true), to: .shipped(id), over: practices)
        }
        #expect(sitting.indexOnward(from: 0, over: practices) == 3)

        sitting.apply(.setCompleted(true), to: .shipped(4), over: practices)
        #expect(sitting.indexOnward(from: 0, over: practices) == 1)
        #expect(sitting.indexOnward(from: 3, over: practices) == nil)
    }

    @Test func theProgressLineCountsThePartSaidOfEveryPractice() {
        let practices = [
            practice(1, nil),
            practice(2, Goal(count: 10, open: false)),
            practice(3, Goal(count: 10, open: false)),
        ]
        var sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        sitting.apply(.setCompleted(true), to: .shipped(1), over: practices)
        sitting.apply(.advance(5, toward: practices[1].goal), to: .shipped(2), over: practices)

        #expect(sitting.fraction(over: practices) == 0.5)

        sitting.apply(.advance(1, toward: practices[2].goal), to: .shipped(3), over: practices)
        #expect(abs(sitting.fraction(over: practices) - 1.6 / 3) < 0.0001)
    }

    @Test func completeFillsACountAndMarksWhatHasNoNumber() {
        let ten = practice(1, Goal(count: 10, open: true))
        let begun = touched(ten, times: 4)
        #expect(ten.finishing(after: begun).map { begun.applying($0, at: .distantPast) } == PracticeProgress(
            count: 10,
            isCompleted: true
        ))
        #expect(ten.finishing(after: touched(ten, times: 12)) == nil)
        #expect(practice(1, nil).finishing(after: .unbegun) == .setCompleted(true))
        #expect(practice(1, .counted).finishing(after: .unbegun) == .setCompleted(true))
    }

    @Test func onlyACountIsAskedAboutBeforeItBeginsAgain() {
        let marked = PracticeProgress(isCompleted: true)
        #expect(!practice(1, nil).losesCount(of: marked))
        #expect(!practice(1, .counted).losesCount(of: marked))
        #expect(practice(1, .counted).losesCount(of: PracticeProgress(count: 3, isCompleted: true)))
        #expect(practice(1, Goal(count: 3, open: false)).losesCount(of: PracticeProgress(count: 3, isCompleted: true)))
    }

    @Test func beginningOneAgainReopensASittingThatWasComplete() {
        let practices = [practice(1, Goal(count: 3, open: false))]
        var sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        sitting.apply(.advance(3, toward: practices[0].goal), to: .shipped(1), over: practices)
        #expect(sitting.endedAt != nil)

        sitting.apply(.restart, to: .shipped(1), over: practices)
        #expect(sitting[.shipped(1)] == .unbegun)
        #expect(sitting.endedAt == nil)
    }
}
