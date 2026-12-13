import CoreText
import Foundation
import SwiftUI
import Testing
@testable import Wird
import WirdData
import WirdDomain

extension GlyphMeasure {
    static func box(of glyphCode: String, in face: CTFont) -> CGRect {
        var characters = Array(glyphCode.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        guard CTFontGetGlyphsForCharacters(face, &characters, &glyphs, characters.count) else { return .null }
        var boxes = [CGRect](repeating: .zero, count: glyphs.count)
        CTFontGetBoundingRectsForGlyphs(face, .horizontal, &glyphs, &boxes, glyphs.count)
        return boxes.reduce(CGRect.null) { $0.union($1) }
            .applying(CGAffineTransform(scaleX: 1 / size, y: 1 / size))
    }
}

/// How the print's measure, gaps and canonical words behave across the whole muṣḥaf.
/// Every page-by-page measure comes from one shared pass — see `MushafSweep`.
struct MushafSurfaceTests {
    @Test(.needsQuran) func everyLineFitsThePrintsMeasureAtItsNaturalGap() throws {
        let sweep = try MushafSweep.measured()

        #expect(
            sweep.linesOverflowingTheMeasure.isEmpty,
            "lines wider than the measure: \(sweep.linesOverflowingTheMeasure.prefix(10))"
        )
    }

    @Test(.needsQuran) func aRubSignStandsApartFromItsWordAsTheWordsDo() throws {
        let page = try #require(try CorpusReader(language: .arabic, translation: .arabic, bundle: .main).mushafPage(17))
        let layout = MushafLayout(page, in: CGSize(width: 402, height: 700), margin: 16, faces: MushafFace())
        let first = layout.marks.filter { $0.ayahID != nil && $0.row == 0 }
        try #require(first.count > 2)
        #expect(first[0].word == first[1].word, "the sign and its word are one word")
        let signGap = first[0].frame.minX - first[1].frame.maxX
        let wordGap = first[1].frame.minX - first[2].frame.maxX
        #expect(signGap > 1 && abs(signGap - wordGap) < 0.001, "sign gap \(signGap), word gap \(wordGap)")
    }

    @Test(.needsQuran) func aPageIsSpacedByItsOwnLinesAndOnlyTheFirstTwoFallBack() throws {
        let sweep = try MushafSweep.measured()

        #expect(
            sweep.pagesFallingBackToThePrintGap == [1, 2],
            "pages with no justified line of their own: \(sweep.pagesFallingBackToThePrintGap)"
        )
        #expect(sweep.pageGaps.allSatisfy { $0 > 0 }, "a page was spaced at nothing")
        #expect(Set(sweep.pageGaps).count > 500, "the pages resolved to \(Set(sweep.pageGaps).count) distinct gaps")
    }

    @Test(.needsQuran) func noCopyPathEmitsAGlyphCode() throws {
        let sweep = try MushafSweep.measured()

        #expect(
            sweep.pagesWhoseCopyCarriesAGlyphCode.isEmpty,
            "pages whose copy carries a glyph code: \(sweep.pagesWhoseCopyCarriesAGlyphCode.prefix(10))"
        )
        #expect(sweep.sawAGlyphCode, "no page carried a glyph code — the check above proved nothing")
    }

    @Test(.needsQuran) func everyWordSpeaksItsCanonicalTextAndNoWordSpeaksACode() throws {
        let sweep = try MushafSweep.measured()

        #expect(
            sweep.wordsWithNothingToReadAloud.isEmpty,
            "words with nothing to read aloud: \(sweep.wordsWithNothingToReadAloud.prefix(10))"
        )
        #expect(
            sweep.pagesWhoseWordsCarryAGlyphCode.isEmpty,
            "pages whose canonical words carry a glyph code: \(sweep.pagesWhoseWordsCarryAGlyphCode.prefix(10))"
        )
    }

    @Test(.needsQuran) func everyWordStandsOnItsPageAndEveryAyahCanBeTouched() throws {
        let sweep = try MushafSweep.measured()
        #expect(sweep.pagesNotWhole.isEmpty, "pages with a line not drawn: \(sweep.pagesNotWhole.sorted().prefix(10))")
        #expect(sweep.wordsOutsideTheirPage.isEmpty)
        #expect(sweep.wordsOverTheNext.isEmpty)
        #expect(sweep.ayatWithNowhereToTouch.isEmpty)
        #expect(sweep.signsTouched == 3 * 6236)
        #expect(sweep.signsMissedByATouch.isEmpty, "end signs a touch misses: \(sweep.signsMissedByATouch.prefix(10))")
    }

    @Test(.needsQuran) func aSurahBeginsWithTheBasmalaWhereItHasOne() throws {
        let app = AppModels.bundledPreview()
        let opening = try #require(try app.corpus.reader().quranSpan(for: .quranAyah(ayahID: 1001)).ayat.first)
        let naba = try #require(try Basmalah.over(78001, using: app.corpus.reader(), in: .english))
        #expect(opening.displayText.hasPrefix(naba.arabic))
        #expect(opening.displayText.count - naba.arabic.count == 2)
        #expect(naba.spoken == opening.canonicalText)
        #expect(try Basmalah.over(1001, using: app.corpus.reader(), in: .english) == nil)
        #expect(try Basmalah.over(9001, using: app.corpus.reader(), in: .english) == nil)
        #expect(try Basmalah.over(2002, using: app.corpus.reader(), in: .english) == nil)
        #expect([2001, 112_001, 114_001].allSatisfy(Basmalah.opens))
    }

    @Test func anAyahLiftsWithStraightSidesWhereItsLinesEndAHairApart() {
        let edges: [CGFloat] = [16, 15.9, 12.6, 16.1]
        let path = LiftedLines(lines: edges.enumerated().map { row, edge in
            CGRect(x: edge, y: CGFloat(row) * 40, width: 386 - edge, height: 40)
        }).path

        #expect([38, 42, 78, 82, 118, 122].allSatisfy {
            path.contains(CGPoint(x: 7, y: $0)) && path.contains(CGPoint(x: 391, y: $0))
        })
        #expect(!path.contains(CGPoint(x: 7, y: -3)))
    }
}
