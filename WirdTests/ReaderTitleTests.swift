import Foundation
import Testing
@testable import Wird
import WirdDomain

@MainActor
@Suite(.needsQuran)
struct ReaderTitleTests {
    private let app = AppModels.bundledPreview(language: .english)
    private let english = Locale(identifier: "en")

    private func title(
        _ ayahID: Int, share: ShareReading? = nil, byPages: Bool = true, isEnded: Bool = false
    ) throws -> ReaderTitle {
        let place = try #require(app.corpus.place(of: ayahID))
        return ReaderTitle(at: place, byPages: byPages, share: share, isEnded: isEnded, in: english)
    }

    @Test func readFreelyItSaysTheSurahAndHowFarItIs() throws {
        let page = try title(2255)
        #expect(page.name == "Al-Baqarah · Juzʾ 3" && page.detail == "Page 42 of 604")
        #expect(page.spokenName == "Al-Baqarah, Juzʾ 3")
        #expect(try title(2255, byPages: false).detail == "Āyah 255 of 286")
    }

    /// A khatm of a juzʾ a time, opened on its last share, pages 582 to 604.
    @Test func inAShareItCountsTheSharesPagesAndSaysWhenTheKhatmIsComplete() throws {
        let practice = Practice(
            id: .own(UUID()), selection: .quranSurahRange(startSurahID: 1, count: 114), goal: nil,
            share: Share(amount: 1, unit: .juz), proof: []
        )
        let program = Program(
            id: .own(UUID()), position: 1, name: "Khatm", arabicName: nil, schedule: nil, practices: [practice]
        )
        let range = try #require(app.corpus.sharedRange(of: practice.selection, by: Share(amount: 1, unit: .juz)))
        let opening = try #require(app.openings.reading(program, as: nil))
        let share = ShareReading(
            opening: opening, practice: practice, range: range, ayat: 78001 ... 114_006, pages: 582 ... 604,
            isKhatm: true
        )

        #expect(try title(78001, share: share).name == "Khatm")
        #expect(try title(78001, share: share).detail == "Page 1 of 23")
        #expect(try title(114_006, share: share).fraction == 1)
        #expect(try title(114_006, share: share, isEnded: true).detail == "Khatm complete")
        #expect(try title(2255, share: share).detail == "Page 42", "a page read in an earlier opening")
    }
}
