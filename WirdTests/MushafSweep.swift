import CoreText
import UIKit
@testable import Wird
import WirdData
import WirdDomain

/// Every measure the muṣḥaf suites take, gathered in one pass over the 604 printed pages.
struct MushafSweep: Sendable {
    var missingOrMisnamedFaces: [Int: String] = [:]
    var pagesWithUncoveredGlyphs: [String] = []

    var advanceInk: [Double] = []
    var advanceInkOutOfBand: [String] = []

    var linesOverflowingTheMeasure: [String] = []
    var pagesNotWhole: Set<Int> = []

    var pageGaps: [CGFloat] = []
    var pagesFallingBackToThePrintGap: [Int] = []

    var pagesWhoseCopyCarriesAGlyphCode: [Int] = []
    var sawAGlyphCode = false

    var wordsWithNothingToReadAloud: [String] = []
    var pagesWhoseWordsCarryAGlyphCode: [Int] = []

    var wordsOutsideTheirPage: [String] = []
    var wordsOverTheNext: [String] = []
    var ayatWithNowhereToTouch: [Int] = []
    var signsMissedByATouch: [String] = []
    var signsTouched = 0

    static let pageRange = 1 ... 604

    static let glyphCodes = UInt32(0xFC41) ... UInt32(0xFCFC)

    static let outcome = Result { try sweep() }

    static func measured() throws -> MushafSweep {
        try outcome.get()
    }

    private static func sweep() throws -> MushafSweep {
        let reader = try CorpusReader(language: .arabic, translation: .arabic, bundle: .main)
        let faces = MushafFace()
        var sweep = MushafSweep()

        for number in pageRange {
            guard let page = try reader.mushafPage(number) else {
                sweep.missingOrMisnamedFaces[number] = "<no page>"
                continue
            }
            guard let measuring = faces.page(number, size: GlyphMeasure.size) else {
                sweep.missingOrMisnamedFaces[number] = "<missing>"
                continue
            }

            let postScriptName = CTFontCopyPostScriptName(measuring) as String
            if postScriptName != MushafFace.resourceName(page: number) {
                sweep.missingOrMisnamedFaces[number] = postScriptName
            }

            let gap = faces.gapEm(for: page)
            sweep.absorbGlyphCoverage(of: page, in: measuring)
            sweep.absorbAdvanceInk(of: page, in: measuring, number: number)
            sweep.absorbDrawnWidths(of: page, in: measuring, number: number)
            sweep.absorbSpacing(gap: gap, number: number)
            sweep.absorbCanonicalText(of: page, number: number)
            for size in [
                CGSize(width: 320, height: 568),
                CGSize(width: 440, height: 956),
                CGSize(width: 956, height: 440),
            ] {
                sweep.absorbLayout(of: page, in: size, faces: faces)
            }
        }
        return sweep
    }

    private mutating func absorbLayout(of page: MushafPage, in size: CGSize, faces: MushafFace) {
        let layout = MushafLayout(page, in: size, margin: 16, faces: faces)
        if !layout.isWhole {
            pagesNotWhole.insert(page.number)
        }
        let room = CGRect(origin: .zero, size: size).insetBy(dx: 15.9, dy: -0.1)
        wordsOutsideTheirPage += layout.marks.filter { !room.contains($0.frame) }.map {
            "page \(page.number) line \($0.row + 1)"
        }
        for (word, next) in zip(layout.marks, layout.marks.dropFirst())
            where word.ayahID != nil && next.ayahID != nil && word.row == next.row && next.frame.maxX > word.frame
            .minX + 0.1
        {
            wordsOverTheNext.append("page \(page.number) line \(word.row + 1)")
        }
        ayatWithNowhereToTouch += page.ayat.map(\.id).filter { layout.bands(of: $0).isEmpty }
        for sign in layout.marks where sign.isAyahEnd {
            if layout.ayahSigned(at: CGPoint(x: sign.frame.midX, y: sign.frame.midY)) != sign.ayahID {
                signsMissedByATouch.append("page \(page.number) line \(sign.row + 1)")
            }
            signsTouched += 1
        }
    }

    private mutating func absorbGlyphCoverage(of page: MushafPage, in face: CTFont) {
        let covered = CTFontCopyCharacterSet(face) as CharacterSet
        var codes = CharacterSet()
        for line in page.lines {
            for word in line.words {
                codes.formUnion(CharacterSet(charactersIn: word.glyph))
            }
        }
        if !covered.isSuperset(of: codes) {
            pagesWithUncoveredGlyphs.append("page \(page.number)")
        }
    }

    private mutating func absorbAdvanceInk(of page: MushafPage, in face: CTFont, number: Int) {
        for line in page.lines where line.kind == .ayah {
            let width = line.words.flatMap(\.pieces).reduce(0.0) { $0 + GlyphMeasure.advance(of: $1, in: face) }
            advanceInk.append(width)
            if width > 16.5 {
                advanceInkOutOfBand.append("page \(number) line \(line.number): \(width) em")
            }
        }
    }

    private mutating func absorbDrawnWidths(
        of page: MushafPage, in face: CTFont, number: Int
    ) {
        for line in page.lines where !line.words.isEmpty {
            let pieces = line.words.flatMap(\.pieces)
            let ink = pieces.reduce(0.0) { $0 + GlyphMeasure.drawnWidth(of: $1, in: face) }
            if ink > Double(MushafFace.printMeasureEm) + 0.0001 {
                linesOverflowingTheMeasure.append("page \(number) line \(line.number)")
            }
        }
    }

    private mutating func absorbSpacing(gap: CGFloat, number: Int) {
        pageGaps.append(gap)
        if gap == MushafFace.printGapEm {
            pagesFallingBackToThePrintGap.append(number)
        }
    }

    private mutating func absorbCanonicalText(of page: MushafPage, number: Int) {
        sawAGlyphCode = sawAGlyphCode || page.lines.contains { line in
            line.words.contains { $0.glyph.unicodeScalars.contains { Self.glyphCodes.contains($0.value) } }
        }
        if page.span.canonicalText.unicodeScalars
            .contains(where: { Self.glyphCodes.contains($0.value) })
        {
            pagesWhoseCopyCarriesAGlyphCode.append(number)
        }

        for line in page.lines {
            for word in line.words {
                if word.text.isEmpty {
                    wordsWithNothingToReadAloud.append("page \(number) line \(line.number)")
                }
                if word.text.unicodeScalars.contains(where: { Self.glyphCodes.contains($0.value) }) {
                    pagesWhoseWordsCarryAGlyphCode.append(number)
                }
            }
        }
    }
}
