import CoreGraphics
import Foundation
import os
import Testing
import UIKit
@testable import Wird
import WirdData
import WirdDomain

/// What cannot be read or drawn of the Qurʾān is said, and never shown in part.
@MainActor
struct UnreadQuranTests {
    @Test func thePartsThatCouldNotBeReadAreReadAgain() {
        let fails = OSAllocatedUnfairLock(initialState: true)
        let corpus = Corpus(language: .english) { language in
            PreviewCorpusReader(language: language, losesSurahs: { fails.withLock(\.self) })
        }
        #expect(corpus.hasQuran && corpus.parts.surahs.isEmpty)

        fails.withLock { $0 = false }
        #expect(corpus.parts.surahs.count == 3)
    }

    @Test(.needsQuran) func aPageWithoutItsFontIsNotWhole() throws {
        let page = try #require(AppModels.bundledPreview(language: .arabic).corpus.page(77))
        let size = CGSize(width: 402, height: 700)
        #expect(MushafLayout(page, in: size, margin: 16, faces: MushafFace()).isWhole)
        let without = MushafFace(bundle: Bundle(for: InTheTests.self))
        #expect(!MushafLayout(page, in: size, margin: 16, faces: without).isWhole)
    }

    @Test(.needsQuran) func aJuzIsOnEveryPageThatHoldsOneOfItsAyat() throws {
        let corpus = AppModels.bundledPreview(language: .arabic).corpus
        var pages: [Int: ClosedRange<Int>] = [:]
        for ayah in corpus.parts.ayat {
            let place = try #require(corpus.place(of: ayah))
            let held = pages[place.juz] ?? place.page ... place.page
            pages[place.juz] = min(held.lowerBound, place.page) ... max(held.upperBound, place.page)
        }
        for juz in Mushaf.juz {
            #expect(corpus.pages(ofJuz: juz) == pages[juz], "juzʾ \(juz)")
        }
        #expect(corpus.pages(ofJuz: 3)?.upperBound == 62 && corpus.pages(ofJuz: 30)?.upperBound == 604)
    }

    @Test func aReadingThatDoesNotOpenIsSaidUntilOneOpens() {
        let app = AppModels.inMemory(Corpus(language: .english) { _ in throw CocoaError(.fileReadCorruptFile) })
        #expect(app.openings.mushaf(at: .quranAyah(ayahID: 2255)) == nil)
        #expect(app.openings.didNotOpen)
    }
}

private final class InTheTests {}

extension OnScreen {
    @MainActor
    struct UnreadPageTests {
        @Test func anAyahsSheetThatCannotBeReadSaysSoWithAWayToTryAgain() async throws {
            let app = AppModels.inMemory(Corpus(language: .english) { _ in throw CocoaError(.fileReadCorruptFile) })
            try await Screen.show(VerseSheet(ayahID: 2255), in: app) { screen in
                try await screen.stop("This text didn’t open.")
                try await screen.stop("Try Again")
            }
        }

        @Test(.needsQuran) func thePhoneMaySleepOnceTheLastReaderHasClosed() async throws {
            let app = AppModels.bundledPreview(language: .english)
            let place = try #require(app.corpus.place(of: 2255))
            let view = QuranReader(MushafOpening(place: place, passage: 2255 ... 2255))
            try await Screen.show(view, in: app) { screen in
                try await screen.stop { $0.accessibilityTraits.contains(.header) }
                #expect(UIApplication.shared.isIdleTimerDisabled)
            }
            try await comes { !UIApplication.shared.isIdleTimerDisabled }
            #expect(!UIApplication.shared.isIdleTimerDisabled)
        }
    }
}
