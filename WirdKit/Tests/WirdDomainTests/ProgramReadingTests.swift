import Foundation
import Testing
import WirdDomain

/// The reading with its sitting, as the reading screen keeps the two together.
private struct Said {
    var practices: [Practice]
    var sitting: Sitting
    var reading: ProgramReading
    var stays = false

    init(_ goals: [Goal?], at start: Int? = nil) {
        practices = goals.enumerated().map {
            Practice(id: .shipped($0 + 1), selection: .dhikr(dhikrID: $0), goal: $1, proof: [])
        }
        sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        reading = ProgramReading(sitting, over: practices, at: start.map { .shipped($0 + 1) })
    }

    mutating func keep(_ act: SittingAct?, of index: Int? = nil) {
        guard let act else { return }
        let before = sitting
        sitting.apply(act, to: practices[index ?? reading.current].id, over: practices)
        if index == nil {
            reading.follow(sitting, from: before, over: practices, staying: stays)
        }
    }

    mutating func touch(_ times: Int = 1) {
        for _ in 0 ..< times {
            keep(reading.touch(sitting, over: practices))
        }
    }

    mutating func touch(at index: Int, _ times: Int = 1) {
        for _ in 0 ..< times {
            keep(reading.touch(index, sitting, over: practices))
        }
    }

    mutating func wait() {
        reading.goOnAfterWaiting(sitting, over: practices)
    }

    func count(_ index: Int) -> Int {
        sitting[practices[index].id].count
    }

    func isSaid(_ index: Int) -> Bool {
        sitting[practices[index].id].isCompleted
    }
}

private let three = Goal(count: 3, open: false)
private let two = Goal(count: 2, open: false)

/// One said three times, one said once, and one said twice.
private func program(at start: Int? = nil) -> Said {
    Said([three, nil, two], at: start)
}

struct ProgramReadingTests {

    // MARK: - Opening

    @Test func itOpensAtTheFirstOneLeftOrTheOneAskedFor() {
        var said = program()
        #expect(said.reading.current == 0)
        said.keep(.setCompleted(true), of: 0)
        #expect(ProgramReading(said.sitting, over: said.practices).current == 1)
        #expect(ProgramReading(said.sitting, over: said.practices, at: said.practices[2].id).current == 2)
    }

    @Test func aCompleteSittingOpensAtItsEnd() {
        var said = program()
        for index in 0 ..< 3 {
            said.keep(.setCompleted(true), of: index)
        }
        let reading = ProgramReading(said.sitting, over: said.practices)
        #expect(reading.current == 2)
        #expect(reading.isEnded)
    }

    // MARK: - A touch

    @Test func theLastCountRestsAndTheNextOneComesUp() {
        var said = program()
        said.touch(2)
        #expect(said.reading.cue.kind == .count)
        #expect(said.reading.wait == nil)
        said.touch()
        #expect(said.reading.wait == .atRest)
        #expect(said.reading.cue.kind == .practiceComplete)
        #expect(said.reading.current == 0, "it stays for a moment")

        said.touch()
        #expect(said.count(0) == 3)
        said.wait()
        #expect(said.reading.current == 1)
        #expect(said.reading.wait == .moved)
        said.touch()
        #expect(!said.isSaid(1), "a quick second touch does not count on the next one")
        said.wait()
        said.touch()
        #expect(said.isSaid(1))
    }

    @Test func touchesNeverMakeTheWaitLonger() {
        var said = program()
        said.touch(3)
        let waiting = said.reading
        said.touch(5)
        #expect(said.reading == waiting)
    }

    @Test func afterTheLastOneComesTheEnd() {
        var said = program(at: 2)
        said.keep(.setCompleted(true), of: 0)
        said.keep(.setCompleted(true), of: 1)
        said.touch(2)
        #expect(said.reading.cue.kind == .sittingComplete)
        #expect(!said.reading.isEnded, "the last one rests too")
        said.wait()
        #expect(said.reading.isEnded)
        #expect(said.reading.current == 2)
    }

    @Test func theEndComesAlsoWhereOneWasLeftEarlier() {
        var said = program(at: 2)
        said.touch(2)
        #expect(said.reading.cue.kind == .practiceComplete)
        said.wait()
        #expect(said.reading.isEnded)
    }

    @Test func aTouchOnACompleteOneGoesOnToTheNextLeft() {
        var said = program()
        said.keep(.setCompleted(true), of: 0)
        said.keep(.setCompleted(true), of: 1)
        said.touch()
        #expect(said.reading.current == 2)
        #expect(said.reading.cue.kind == .swipe)
        #expect(said.reading.wait == .moved)
    }

    @Test func aTouchAtTheEndDoesNothing() {
        var said = program(at: 2)
        said.touch(2)
        said.wait()
        said.wait()
        let ended = said.reading.isEnded
        said.touch()
        #expect(ended)
        #expect(said.reading.isEnded)
        #expect(said.reading.current == 2)
        #expect(said.count(2) == 2)
    }

    @Test func aCountThatMayGoPastItsNumberNeverGoesOnByItself() {
        var said = Said([Goal(count: 2, open: true), nil])
        said.touch(5)
        #expect(said.count(0) == 5)
        #expect(said.reading.wait == nil)
        #expect(said.reading.current == 0)
    }

    @Test func aCountWithNoNumberIsOnlyCountedUntilItIsMarked() {
        var said = Said([.counted, nil])
        said.touch(2)
        #expect(said.reading.cue.kind == .count)

        var marked = Said([.counted, nil])
        marked.keep(.setCompleted(true), of: nil)
        #expect(marked.reading.cue.kind == .practiceComplete)
        #expect(marked.reading.wait == nil)
    }

    @Test func eachTouchIsFeltAnew() {
        var said = program()
        said.touch()
        let first = said.reading.cue
        said.touch()
        #expect(said.reading.cue != first)
    }

    // MARK: - Moving

    @Test func goingPastTheLastOneIsTheEndAndGoingBackLeavesIt() {
        var said = program(at: 2)
        let goesOn = said.reading.step(1, among: 3)
        #expect(!goesOn)
        #expect(said.reading.isEnded)
        let goesBack = said.reading.step(-1, among: 3)
        #expect(goesBack)
        #expect(said.reading.current == 1)
        #expect(!said.reading.isEnded)
    }

    @Test func beforeTheFirstOneThereIsNothing() {
        var said = program()
        let goesBack = said.reading.step(-1, among: 3)
        #expect(!goesBack)
        #expect(said.reading == program().reading)
    }

    @Test func oneChosenIsGoneToAtOnce() {
        var said = program()
        said.touch(3)
        said.reading.move(to: 2)
        #expect(said.reading.wait == nil)
        #expect(said.reading.moves == 1)
        said.touch()
        #expect(said.count(2) == 1)
        said.reading.move(to: 2)
        #expect(said.reading.moves == 2, "a list scrolled away comes back to it")
    }

    @Test func aFingerOnTheListHoldsTheRest() {
        var said = program()
        said.touch(3)
        said.reading.hold(true)
        #expect(said.reading.runningWait == nil)
        said.reading.hold(false)
        #expect(said.reading.runningWait == .atRest)

        said.wait()
        said.reading.hold(true)
        #expect(said.reading.runningWait == .moved, "only a Practice at rest is held")
    }
}

/// Scroll, where the list stays in its place unless the reader wants the next Practice brought up.
struct ProgramReadingInScrollTests {
    @Test func aTouchCountsTheOneTouchedAndNothingMoves() {
        var said = program()
        said.stays = true
        said.touch(at: 2)
        #expect(said.count(2) == 1)
        #expect(said.reading.current == 2)
        #expect(said.reading.moves == 0)
    }

    @Test func noTouchIsLostWhereTheListStays() {
        var said = program()
        said.stays = true
        said.touch(at: 0, 3)
        #expect(said.reading.wait == nil, "nothing rises under the finger")
        said.touch(at: 1)
        #expect(said.isSaid(1))
        said.touch(at: 2, 2)
        #expect(said.isSaid(2))
        #expect(said.reading.wait == .atRest, "the end still comes after a rest")
        said.wait()
        #expect(said.reading.isEnded)
    }

    @Test func touchesWaitWhereTheNextOneIsBroughtUp() {
        var said = program()
        said.touch(at: 0, 3)
        said.wait()
        #expect(said.reading.current == 1)
        #expect(said.reading.moves == 1)
        said.touch(at: 1)
        #expect(!said.isSaid(1))
    }

    @Test func aCompleteOneIsLeftAloneAndAnOpenCountGoesPast() {
        var said = Said([two, Goal(count: 2, open: true)])
        said.stays = true
        said.touch(at: 0, 4)
        #expect(said.count(0) == 2)
        #expect(said.reading.current == 0)
        said.touch(at: 1, 5)
        #expect(said.count(1) == 5)
    }

    @Test func theListComingToRestSaysWhereTheReaderIs() {
        var said = program()
        said.reading.rest(at: 1)
        #expect(said.reading.current == 1)
        #expect(said.reading.moves == 0, "the list is there already")
    }

    @Test func theListComingToRestTakesNoEndAway() {
        var said = program(at: 2)
        said.touch(2)
        said.reading.rest(at: 0)
        #expect(said.reading.current == 2, "the end is on its way")
        said.wait()
        said.wait()
        said.reading.rest(at: 0)
        #expect(said.reading.current == 0)
        #expect(said.reading.isEnded)
    }
}

struct ProgramReadingTakenBackTests {
    @Test func oneTakenBackIsNoLongerTheEnd() {
        var said = program(at: 2)
        said.touch(2)
        said.wait()
        said.wait()
        let cue = said.reading.cue
        said.keep(.restart)
        #expect(!said.reading.isEnded)
        #expect(said.reading.cue == cue)
        #expect(said.count(2) == 0)
    }

    @Test func aPracticeCheckedInContentsMovesNothing() {
        var said = program()
        said.keep(.setCompleted(true), of: 1)
        said.reading.check(said.practices[1].id, in: said.sitting, over: said.practices)
        #expect(said.reading.current == 0)
        #expect(said.reading.wait == nil)
        #expect(said.reading.cue.kind == .practiceComplete)
        #expect(!said.reading.isEnded)
    }

    @Test func theLastOneCheckedInContentsIsTheEndAndTakenBackItIsNot() {
        var said = program()
        for index in 0 ..< 3 {
            said.keep(.setCompleted(true), of: index)
        }
        said.reading.check(said.practices[2].id, in: said.sitting, over: said.practices)
        #expect(said.reading.isEnded)
        #expect(said.reading.cue.kind == .sittingComplete)

        said.keep(.restart, of: 1)
        said.reading.check(said.practices[1].id, in: said.sitting, over: said.practices)
        #expect(!said.reading.isEnded)
    }

    @Test func aNumberMadeSmallerThanTheCountFinishesIt() {
        var said = program()
        said.touch(2)
        let before = said.sitting
        let smaller = Goal(count: 2, open: false)
        said.sitting.setGoal(smaller, of: said.practices[0].id, over: said.practices)
        said.practices = said.sitting.counting(said.practices)
        said.reading.follow(said.sitting, from: before, over: said.practices)
        #expect(said.reading.wait == .atRest)

        var untouched = program()
        let unsaid = untouched.sitting
        untouched.sitting.setGoal(smaller, of: untouched.practices[0].id, over: untouched.practices)
        untouched.reading.follow(untouched.sitting, from: unsaid, over: untouched.practices)
        #expect(untouched.reading == program().reading)
    }
}
