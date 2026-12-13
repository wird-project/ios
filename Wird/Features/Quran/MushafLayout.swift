import CoreText
import SwiftUI
import WirdDomain

/// Where everything on a page stands. Drawing, touch and VoiceOver all read it.
struct MushafLayout {
    struct Mark {
        let line: CTLine
        /// Where the pen starts, measured down from the top.
        let origin: CGPoint
        /// The mark's width over its line's whole height.
        let frame: CGRect
        let row: Int
        let ayahID: Int?
        let isAyahEnd: Bool
        /// Its place in its āyah, where the print sets it a word at a time.
        var word: Int?
    }

    /// A sūrah's name or its basmala, the whole width of the column.
    struct Heading: Identifiable {
        let id: Int
        /// `nil` is a basmala.
        let surah: Int?
        let frame: CGRect
    }

    /// As the King Fahd Complex prints it: a banner and a basmala take a line like any other.
    static let lineHeight: CGFloat = 1.777
    /// Short of the line, so the marks the line under it raises stay clear of it: at-Tawbah's come nearest.
    private static let bannerHeight: CGFloat = 1.3
    private static let bannerNameSize: CGFloat = 1.05
    private static let basmalaWidth: CGFloat = 9.29
    private static let fullPage = 15

    let marks: [Mark]
    let headings: [Heading]
    /// Where each sūrah's frame stands, by its line.
    let banners: [Int: CGRect]
    /// Whether every line is drawn: one whose font cannot be read is not.
    let isWhole: Bool

    init(_ page: MushafPage, in size: CGSize, margin: CGFloat, faces: MushafFace) {
        let height = CGFloat(page.lines.count) * Self.lineHeight
        let fontSize = min(
            (size.width - 2 * margin) / MushafFace.printMeasureEm,
            size.height / (CGFloat(max(page.lines.count, Self.fullPage)) * Self.lineHeight)
        )
        let measure = fontSize * MushafFace.printMeasureEm
        let left = (size.width - measure) / 2
        var top = (size.height - fontSize * height) / 2
        let face = faces.page(page.number, size: fontSize)
        let gap = fontSize * faces.gapEm(for: page)

        var marks: [Mark] = []
        var headings: [Heading] = []
        var banners: [Int: CGRect] = [:]
        for (row, line) in page.lines.enumerated() {
            let slot = CGRect(x: left, y: top, width: measure, height: fontSize * Self.lineHeight)
            top = slot.maxY
            switch line.kind {
            case .ayah:
                guard let face else { continue }
                marks += Self.words(of: line, row: row, in: slot, face: face, gap: gap)
            case .surahName:
                headings.append(Heading(id: row, surah: line.surah, frame: slot))
                banners[row] = slot.insetBy(dx: 0, dy: (slot.height - fontSize * Self.bannerHeight) / 2)
                let code = MushafFace.header(surah: line.surah ?? 0)
                if let face = faces.bannerName(code, size: fontSize * Self.bannerNameSize) {
                    let name = Glyph(code, face)
                    marks.append(name.mark(at: slot.midX - name.width / 2, in: slot, row: row))
                }
            case .basmala:
                headings.append(Heading(id: row, surah: nil, frame: slot))
                let width = fontSize * Self.basmalaWidth
                marks += Self.centred(MushafFace.basmala, inkWidth: width, in: slot, row: row, face: faces.common)
            }
        }
        self.marks = marks
        self.headings = headings
        self.banners = banners
        isWhole = Set(marks.map(\.row)).count == page.lines.count
    }

    /// An āyah's own part of each line it stands on.
    func bands(of ayahID: Int) -> [CGRect] {
        Dictionary(grouping: marks.filter { $0.ayahID == ayahID }, by: \.row)
            .sorted { $0.key < $1.key }
            .map(\.value.frame)
    }

    func ayah(under row: Int) -> Int? {
        marks.first { $0.row > row && $0.ayahID != nil }?.ayahID
    }

    /// The āyah whose end sign was touched, with 44 points around it.
    func ayahSigned(at place: CGPoint) -> Int? {
        marks
            .filter {
                $0.isAyahEnd && $0.frame.insetBy(dx: ($0.frame.width - 44) / 2, dy: ($0.frame.height - 44) / 2)
                    .contains(place)
            }
            .min { abs($0.frame.midX - place.x) < abs($1.frame.midX - place.x) }?
            .ayahID
    }

    // MARK: - Setting a line

    private struct Glyph {
        let line: CTLine
        let width: CGFloat
        let ascent: CGFloat
        let descent: CGFloat

        init(_ code: String, _ face: CTFont) {
            line = CTLineCreateWithAttributedString(NSAttributedString(string: code, attributes: [
                kCTFontAttributeName as NSAttributedString.Key: face,
                kCTForegroundColorFromContextAttributeName as NSAttributedString.Key: true,
            ]))
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
            self.ascent = ascent
            self.descent = descent
        }

        func mark(at left: CGFloat, in slot: CGRect, row: Int, word: MushafWord? = nil) -> Mark {
            Mark(
                line: line,
                origin: CGPoint(x: left, y: slot.midY + (ascent - descent) / 2),
                frame: CGRect(x: left, y: slot.minY, width: width, height: slot.height),
                row: row, ayahID: word?.ayahID, isAyahEnd: word?.isAyahEnd ?? false, word: word?.position
            )
        }
    }

    private static func words(of line: MushafLine, row: Int, in slot: CGRect, face: CTFont, gap: CGFloat) -> [Mark] {
        let pieces = line.words.flatMap { word in word.pieces.map { (word, Glyph($0, face)) } }
        let ink = pieces.map(\.1.width).reduce(0, +)
        let gaps = CGFloat(max(pieces.count - 1, 0))
        let between = gaps == 0 ? gap : min(gap, max(0, (slot.width - ink) / gaps))
        var right = slot.midX + (ink + between * gaps) / 2
        return pieces.map { word, glyph in
            defer { right -= glyph.width + between }
            return glyph.mark(at: right - glyph.width, in: slot, row: row, word: word)
        }
    }

    /// A glyph whose ink is `inkWidth` wide, centred on its line.
    private static func centred(
        _ code: String,
        inkWidth: CGFloat,
        in slot: CGRect,
        row: Int,
        face: (CGFloat) -> CTFont?
    ) -> [Mark] {
        guard !code.isEmpty, let probe = face(GlyphMeasure.size), case let drawn = ink(of: code, in: probe).width,
              drawn > 0,
              let sized = face(GlyphMeasure.size * inkWidth / drawn)
        else { return [] }
        let box = ink(of: code, in: sized)
        return [Mark(
            line: Glyph(code, sized).line, origin: CGPoint(x: slot.midX - box.midX, y: slot.midY + box.midY),
            frame: CGRect(x: slot.midX - inkWidth / 2, y: slot.minY, width: inkWidth, height: slot.height),
            row: row, ayahID: nil, isAyahEnd: false
        )]
    }

    private static func ink(of code: String, in face: CTFont) -> CGRect {
        var characters = Array(code.utf16)
        var glyph = CGGlyph(0)
        CTFontGetGlyphsForCharacters(face, &characters, &glyph, 1)
        return CTFontCreatePathForGlyph(face, glyph, nil)?.boundingBoxOfPath ?? .zero
    }
}
