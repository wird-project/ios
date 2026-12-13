import Foundation
import Testing
@testable import WirdDomain

/// A reading of the Qurʾān in shares, from one opening to the next.
struct SharedReadingTests: SittingBench {
    @Test func aShareEndsOnItsUnitsMarkAndAyatAreCountedFromThePlace() {
        let pages = SharedRange(amount: 2, ayat: Self.ayat)
        #expect(pages.start(after: nil) == 1)
        #expect(pages.end(from: 1) == 6)
        #expect(pages.start(after: 4) == 5)
        #expect(pages.end(from: 5) == 9, "a page already begun counts as one")
        #expect(pages.end(from: 10) == 12, "the last share is what is left")
        #expect(pages.start(after: 12) == nil)

        let five = SharedRange(amount: 5, ayat: Self.ayat.map { .init(id: $0.id, unit: $0.id) })
        #expect(five.end(from: 3) == 7)
    }

    @Test func theSharesLeftRunFromThePlaceAndEachEndsWhereEndFromSays() {
        let pages = SharedRange(amount: 2, ayat: Self.ayat)
        let bounds = { (place: Int?) in pages.shares(after: place).map { [$0.first!.id, $0.last!.id] } }
        #expect(bounds(nil) == [[1, 6], [7, 12]])
        #expect(bounds(4) == [[5, 9], [10, 12]])
        #expect(bounds(4).map { pages.end(from: $0[0]) } == [9, 12])
        #expect(bounds(12).isEmpty)
    }

    @Test func eachOpeningReadsOnFromThePlaceAndTheRangeIsDoneOnce() throws {
        let program = Self.reading(resets: .monthly)
        let range = SharedRange(amount: 2, ayat: Self.ayat)
        let first = try evaluator.period(for: program, at: try at(19, hour: 9), context: context)
        let second = try evaluator.period(for: program, at: try at(21, hour: 9), context: context)
        var sitting = Sitting(saying: program.practices, in: first)
        func read(through ayah: Int, in period: ResetPeriod) {
            let act = SittingAct.read(through: ayah, range: range, opening: period.window?.startAt)
            sitting.apply(act, to: .shipped(1), over: program.practices)
        }

        read(through: 4, in: first)
        #expect(!sitting.isSaid(over: program.practices, in: first.window), "stopping early left the share unfinished")
        read(through: 7, in: first)
        #expect(sitting.isSaid(over: program.practices, in: first.window))
        #expect(sitting.belongs(to: second))
        #expect(!sitting.isSaid(over: program.practices, in: second.window), "the next opening owes its own share")

        read(through: 12, in: second)
        let progress = sitting[.shipped(1)]
        #expect(progress.openings.map(\.fromAyahID) == [1, 8])
        #expect(progress.openings.map(\.throughAyahID) == [7, 12])
        #expect(progress.place == 12 && progress.isCompleted)
        #expect(sitting.belongs(to: second), "a range finished early is done until the reset")
    }

    @Test func aReadingCarriedOverGivesWayToThePeriodsOwnOnceItEnds() throws {
        let program = Self.reading(resets: .weekly)
        let range = SharedRange(amount: 2, ayat: Self.ayat)
        let before = try evaluator.period(for: program, at: try at(12, hour: 9), context: context)
        var unfinished = Sitting(saying: program.practices, in: before)
        unfinished.apply(
            .read(through: 6, range: range, opening: before.window?.startAt), to: .shipped(1), over: program.practices
        )

        let monday = try evaluator.period(for: program, at: try at(17, hour: 9), context: context)
        let tuesday = try evaluator.period(for: program, at: try at(18, hour: 9), context: context)
        var carried = Sitting(carryingOn: unfinished, saying: program.practices, in: monday)
        #expect(carried[.shipped(1)] == PracticeProgress(place: 6), "only the place goes on, nothing that was kept")

        carried.apply(
            .read(through: 12, range: range, opening: monday.window?.startAt), to: .shipped(1), over: program.practices
        )
        #expect(carried.belongs(to: monday))
        #expect(!carried.belongs(to: tuesday), "the next opening begins the period's own reading")
    }

    @Test func aReadingThatNeverStartsOverBeginsAgainAtTheOpeningAfterItsLastShare() throws {
        let program = Self.reading(resets: .never)
        let range = SharedRange(amount: 9, ayat: Self.ayat)
        let today = try evaluator.period(for: program, at: try at(19, hour: 9), context: context)
        let tomorrow = try evaluator.period(for: program, at: try at(20, hour: 9), context: context)
        var sitting = Sitting(saying: program.practices, in: today)

        sitting.apply(
            .read(through: 12, range: range, opening: today.window?.startAt), to: .shipped(1), over: program.practices
        )
        #expect(sitting.belongs(to: today) && sitting.isSaid(over: program.practices, in: today.window))
        #expect(!sitting.belongs(to: tomorrow))
    }

    @Test func anUntimedReadingOpensANewLineOnceTheLastShareWasRead() {
        let range = SharedRange(amount: 1, ayat: Self.ayat)
        var progress = PracticeProgress.unbegun
        for ayah in [2, 3, 6] {
            progress = progress.applying(.read(through: ayah, range: range, opening: nil), at: .now)
        }

        #expect(progress.openings.map(\.fromAyahID) == [1, 4])
        #expect(progress.openings.map(\.isRead) == [true, true])
    }

    @Test func aReadingHoldsOneQuranPracticeAndOnlyItsShareStandsAloneOnARangeWithNoCount() {
        func program(_ resets: Schedule.Reset, _ practices: [Practice]) -> Program {
            Self.program(resets: resets, practices: practices, isReading: true)
        }
        func reading(
            _ selection: Selection, goal: Goal? = nil, by share: Share? = Share(amount: 1, unit: .juz)
        ) -> Practice {
            Practice(id: .shipped(1), selection: selection, goal: goal, share: share, proof: [])
        }
        let whole = reading(.quranJuzRange(startJuzID: 1, count: 30))

        #expect(program(.monthly, [whole]).isSound)
        #expect(program(.never, [whole]).isSound)
        #expect(!program(.daily, [whole]).isSound)
        #expect(!program(.monthly, [whole] + Self.practices).isSound)
        #expect(!program(.monthly, [reading(.quranAyah(ayahID: 2255))]).isSound)
        #expect(!program(.monthly, [reading(.quranSurah(surahID: 2), goal: .counted)]).isSound)
        #expect(!program(.never, Self.practices).isSound)

        let allOfIt = reading(.quranAyah(ayahID: 2255), by: .whole)
        #expect(program(.daily, [allOfIt]).isSound)
        #expect(program(.never, [allOfIt]).isSound)

        let read = reading(.quranSurah(surahID: 67), by: nil)
        #expect(program(.daily, [read]).isSound)
        #expect(!program(.never, [read]).isSound)
        #expect(!program(.daily, [read, read]).isSound)
        #expect(!program(.daily, Array(Self.practices.prefix(1))).isSound)
        #expect(!Self.program(resets: .monthly, practices: [whole]).isSound)
        #expect(Self.program(resets: .daily, practices: [read] + Self.practices).isSound)
    }
}
