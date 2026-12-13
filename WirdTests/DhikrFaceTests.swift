import CoreText
import Testing
import UIKit
@testable import Wird
import WirdData
import WirdDomain
import WirdUI

struct DhikrFaceTests {
    @Test func everyBundledDhikrShapesInOneFaceWithNoMissingGlyph() throws {
        let reader = try CorpusReader(language: .arabic, translation: .arabic, bundle: .main)
        let units = try reader.corpusInfo().dhikrUnits
        let dhikrFace = UIFont.preferredFont(forTextStyle: .title3)
        let quranFace = try #require(UIFont(name: QuranFace.postScriptName, size: 26))
        var checked = 0

        let idBound = 2 * units

        for id in stride(from: 1, through: idBound, by: 1) {
            guard checked < units else { break }
            guard let dhikr = try reader.dhikr(id: id) else { continue }
            let text = dhikr.arabic
            let face = dhikr.verse == nil ? dhikrFace : quranFace
            let line = CTLineCreateWithAttributedString(
                NSAttributedString(string: text, attributes: [.font: face])
            )
            var arabicFaces: Set<String> = []

            for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
                let attributes = CTRunGetAttributes(run) as NSDictionary
                let name = try #require(attributes[kCTFontAttributeName] as? UIFont).fontName
                let span = CTRunGetStringRange(run)
                let range = NSRange(location: span.location, length: span.length)
                let characters = (text as NSString).substring(with: range)
                var glyphs = [CGGlyph](repeating: 0, count: CTRunGetGlyphCount(run))
                CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)

                #expect(!glyphs.contains(0), "dhikr \(id) has a character \(name) cannot draw: \(scalars(characters))")
                #expect(name != "LastResort", "dhikr \(id) fell back to tofu: \(scalars(characters))")
                if LocalizationTests.containsArabicScript(characters) {
                    arabicFaces.insert(name)
                }
            }
            #expect(
                arabicFaces.count == 1,
                "dhikr \(id) is shaped across \(arabicFaces.sorted()), so a mark can detach from its letter"
            )
            checked += 1
        }
        #expect(
            checked == units && checked > 0,
            "only \(checked) of the \(units) dhikr the corpus declares have an id in 1…\(idBound)"
        )
    }

    private func scalars(_ string: String) -> String {
        string.unicodeScalars.map { String(format: "U+%04X", $0.value) }.joined(separator: " ")
    }
}
