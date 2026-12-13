import Foundation
import Testing
@testable import WirdDomain

struct ProgressRulesTests {
    private let thirtyThree = Goal(count: 33, open: false)
    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    @Test func reachingTheGoalCompletesThePractice() {
        var progress = PracticeProgress.unbegun
        for _ in 1 ... 32 {
            progress = progress.applying(.advance(1, toward: thirtyThree), at: now)
        }

        #expect(progress.count == 32)
        #expect(!progress.isCompleted)

        progress = progress.applying(.advance(1, toward: thirtyThree), at: now)

        #expect(progress.count == 33)
        #expect(progress.isCompleted)
    }

    @Test func advancingWithoutAGoalNeverCompletesAnything() {
        var progress = PracticeProgress.unbegun
        for _ in 1 ... 50 {
            progress = progress.applying(.advance(1, toward: nil), at: now)
        }

        #expect(progress.count == 50)
        #expect(!progress.isCompleted)
    }

    @Test func aPracticeCanBeCompleteAtZero() {
        let progress = PracticeProgress.unbegun.applying(.setCompleted(true), at: now)

        #expect(progress.count == 0)
        #expect(progress.isCompleted)
    }

    @Test func unmarkingCompletionLeavesTheCountAlone() {
        var progress = PracticeProgress.unbegun.applying(.advance(33, toward: thirtyThree), at: now)
        progress = progress.applying(.setCompleted(false), at: now)

        #expect(progress.count == 33)
        #expect(!progress.isCompleted)
    }

    @Test func anOpenGoalKeepsCountingPastTheTarget() {
        let open = Goal(count: 33, open: true)
        var progress = PracticeProgress.unbegun.applying(.advance(33, toward: open), at: now)
        progress = progress.applying(.advance(5, toward: open), at: now)

        #expect(progress.count == 38)
        #expect(progress.isCompleted)
    }

    @Test func correctingACountLeavesCompletionAlone() {
        var progress = PracticeProgress.unbegun.applying(.advance(33, toward: thirtyThree), at: now)
        #expect(progress.isCompleted)

        progress = progress.applying(.advance(-1, toward: thirtyThree), at: now)

        #expect(progress.count == 32)
        #expect(progress.isCompleted, "a correction un-completed a Practice the reader never un-completed")
    }

    @Test func aHandCompletedPracticeSurvivesACorrection() {
        var progress = PracticeProgress.unbegun.applying(.setCompleted(true), at: now)
        progress = progress.applying(.advance(1, toward: thirtyThree), at: now)
        progress = progress.applying(.advance(-1, toward: thirtyThree), at: now)

        #expect(progress.count == 0)
        #expect(progress.isCompleted)
    }

    @Test func aCountNeverFallsBelowZero() {
        let progress = PracticeProgress.unbegun
            .applying(.advance(2, toward: thirtyThree), at: now)
            .applying(.advance(-5, toward: thirtyThree), at: now)

        #expect(progress.count == 0)
    }

    @Test func aCountWithNoNumberToReachIsFinishedFromItsFirstSaying() {
        let once = PracticeProgress.unbegun.applying(.advance(1, toward: .counted), at: now)
        let more = once.applying(.advance(46, toward: .counted), at: now)

        #expect(once.isCompleted)
        #expect(more.count == 47 && more.isCompleted)
    }

    @Test func aSittingIsCompleteOnlyWhenEveryPracticeIs() {
        let practices = [Self.practice(id: 1), Self.practice(id: 2)]
        var sitting = Self.empty

        sitting.apply(.setCompleted(true), to: .shipped(1), over: practices)
        #expect(!sitting.isComplete(over: practices))
        #expect(sitting.resumeIndex(over: practices) == 1)

        sitting.apply(.setCompleted(true), to: .shipped(2), over: practices)
        #expect(sitting.isComplete(over: practices))
        #expect(sitting.resumeIndex(over: practices) == nil)
    }

    @Test func resumptionReturnsToTheFirstIncompletePractice() {
        let practices = (1 ... 4).map { Self.practice(id: $0) }
        var sitting = Self.empty
        sitting.apply(.setCompleted(true), to: .shipped(3), over: practices)

        #expect(sitting.resumeIndex(over: practices) == 0)

        sitting.apply(.setCompleted(true), to: .shipped(1), over: practices)
        #expect(sitting.resumeIndex(over: practices) == 1)
    }

    @Test func anUntouchedPracticeHasNoEntryAndReadsUnbegun() {
        var sitting = Self.empty
        sitting.apply(.advance(1, toward: nil), to: .shipped(7), over: [])

        #expect(sitting.progress.count == 1)
        #expect(sitting[.shipped(9)] == .unbegun)
        #expect(sitting.progress[.shipped(9)] == nil)
    }

    @Test func aShareReadEarlyMovesThePlaceAndLeavesTheTimeThatComesToBeRead() {
        // Twelve āyāt, three to a page.
        let range = SharedRange(amount: 1, ayat: (1 ... 12).map { SharedRange.Ayah(id: $0, unit: ($0 + 2) / 3) })
        let last = Date(timeIntervalSince1970: 1_787_000_000), next = last + 86400
        func read(_ progress: inout PracticeProgress, _ ayah: Int, in opening: Date, early: Bool, at instant: Date) {
            progress = progress.applying(
                .read(through: ayah, range: range, opening: opening, isEarly: early), at: instant
            )
        }
        var progress = PracticeProgress.unbegun
        read(&progress, 3, in: last, early: false, at: last + 60)
        for ayah in [5, 6] {
            read(&progress, ayah, in: last, early: true, at: last + 20 * 3600)
        }

        #expect(progress.place == 6)
        #expect(progress.line(of: last)?.throughAyahID == 3)
        #expect(progress.earlyLine(since: last)?.isRead == true)
        #expect(progress.line(of: next) == nil && progress.earlyLine(since: next) == nil)

        read(&progress, 5, in: last, early: true, at: last + 21 * 3600)
        #expect(progress.openings.map(\.throughAyahID) == [3, 5], "going back in it shortens its line")

        read(&progress, 6, in: last, early: true, at: last + 21 * 3600)
        read(&progress, 9, in: next, early: false, at: next + 60)
        #expect(progress.openings.map(\.fromAyahID) == [1, 4, 7])
        #expect(progress.line(of: next)?.isRead == true)
    }

    @Test func anOpeningKeptByAnOlderBuildWasNotEarly() throws {
        let kept = #"{"openedAt":0,"fromAyahID":1001,"throughAyahID":1003,"isRead":true}"#
        let opening = try JSONDecoder().decode(PracticeProgress.Opening.self, from: Data(kept.utf8))

        #expect(!opening.isEarly && opening.isRead && opening.throughAyahID == 1003)
    }

    // MARK: - Fixtures

    private static let empty = Sitting(saying: [], in: .untimed(.shipped(2701)))

    private static func practice(id: Int) -> Practice {
        Practice(id: .shipped(id), selection: .dhikr(dhikrID: id), goal: nil, proof: [])
    }
}
