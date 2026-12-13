import CoreText
import Foundation

/// How wide a muṣḥaf font draws a glyph, as a part of its size.
enum GlyphMeasure {
    /// The size glyphs are measured at: large, so that nothing is lost to rounding.
    static let size: CGFloat = 1000

    /// The width the font's table gives the glyph, in ems.
    static func advance(of glyphCode: String, in face: CTFont) -> Double {
        var characters = Array(glyphCode.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        guard CTFontGetGlyphsForCharacters(face, &characters, &glyphs, characters.count) else {
            return .nan
        }
        return CTFontGetAdvancesForGlyphs(face, .horizontal, &glyphs, nil, glyphs.count) / Double(size)
    }

    /// The width the glyph is drawn at, in ems. 56 signs at an āyah's end are kerned, which only CoreText's line knows.
    static func drawnWidth(of glyphCode: String, in face: CTFont) -> Double {
        let line = CTLineCreateWithAttributedString(
            NSAttributedString(string: glyphCode, attributes: [kCTFontAttributeName as NSAttributedString.Key: face])
        )
        return CTLineGetTypographicBounds(line, nil, nil, nil) / Double(size)
    }
}
