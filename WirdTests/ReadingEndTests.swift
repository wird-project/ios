import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What the end of a sitting offers, on a Program of five Practices.
@MainActor
struct ReadingEndTests {
    private let app = AppModels.bundledPreview(language: .english)
    private let english = Locale(identifier: "en")

    private func opening(saying said: [Int]) throws -> ReadingOpening {
        let program = try #require(app.stores.library.programs.first { $0.id == .shipped(9501) })
        var opening = try #require(app.openings.reading(program, as: nil))
        for index in said {
            opening = app.openings.record(.setCompleted(true), on: program.practices[index].id, in: opening)
        }
        return opening
    }

    private func unfinished(in opening: ReadingOpening, besides current: Int) -> UnfinishedPractice? {
        UnfinishedPractice(
            of: opening, besides: current,
            words: { app.corpus.words(of: $0, notes: app.stores.notes) }, in: english
        )
    }

    @Test func itAsksForTheFirstOneLeftButTheOneOnTheScreen() throws {
        let opening = try opening(saying: [1])
        #expect(unfinished(in: opening, besides: 4)?.index == 0)
        #expect(unfinished(in: opening, besides: 4)?.title == "Finish Practice 1")
        #expect(unfinished(in: opening, besides: 0)?.index == 2)
        #expect(try unfinished(in: self.opening(saying: [0, 1, 2, 3]), besides: 4) == nil)
    }

    @Test func aCountLeftPartWaySaysHowFarItCame() throws {
        var opening = try opening(saying: [0, 1])
        let counted = opening.practices[2]
        #expect(unfinished(in: opening, besides: 4)?.detail == nil)
        opening = app.openings.record(.advance(2, toward: counted.goal), on: counted.id, in: opening)
        let left = try #require(unfinished(in: opening, besides: 4))
        #expect(left.detail != nil)
        #expect(left.share == 2.0 / 3)
    }

    @Test(.needsQuran) func aReadingOfTheQuranOpenNowIsOfferedFirst() throws {
        let app = AppModels.bundledPreview(language: .english) { .noonInMakkah }
        [2701, 1001, 11901].forEach { app.stores.myWird.add(.shipped($0)) }
        let others = app.openings.openNow(besides: .shipped(9501))
        try #require(!others.isEmpty && others.allSatisfy { !$0.program.readsTheQuran })

        app.readInSharesForUITesting(read: 0)
        let offered = app.openings.openNow(besides: .shipped(9501))
        let reading = try #require(offered.first)
        #expect(reading.program.sharedPractice != nil)
        #expect(offered.count == others.count + 1)
        #expect(app.openings.openNow(besides: reading.program.id).count == others.count)
        #expect(app.openings.line(reading, in: english) == "Read · Juzʾ 1")

        let share = try #require(app.openings.share(of: reading.program, as: reading.entry)?.share)
        app.openings.read(share, through: share.ayat.upperBound)
        #expect(app.openings.openNow(besides: .shipped(9501)).count == others.count, "read, it is offered no more")
    }

    @Test func voiceOverHearsWhetherAllIsCompleteAndTheFirstOffer() throws {
        let begun = try opening(saying: [])
        #expect(begun.spokenEnd(unfinished(in: begun, besides: 4), next: nil, in: english) == "Finish Practice 1")
        #expect(begun.spokenEnd(nil, next: nil, in: english) == "Later")
        let said = try opening(saying: [0, 1, 2, 3, 4])
        #expect(said.spokenEnd(nil, next: nil, in: english) == "All complete, Done")
        #expect(said.spokenEnd(nil, next: said.program, in: english).hasPrefix("All complete, Next: When mounting"))
    }
}
