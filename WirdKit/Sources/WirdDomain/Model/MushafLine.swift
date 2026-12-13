import Foundation

/// One printed line: either set text, a surah header, or a basmala.
public struct MushafLine: Sendable, Equatable, Identifiable {
    /// The corpus's own vocabulary (`quran_page_line.kind`), verbatim.
    public enum Kind: String, Sendable {
        case ayah
        case surahName = "surah_name"
        case basmala
    }

    /// 1…15, or 1…8 on pages 1 and 2.
    public let number: Int

    /// What the line holds.
    public let kind: Kind

    /// Set on `surahName` lines.
    public let surah: Int?

    /// The words the print sets on this line, empty for a surah header or a basmala.
    public let words: [MushafWord]

    public var id: Int { number }

    public init(number: Int, kind: Kind, surah: Int?, words: [MushafWord]) {
        self.number = number
        self.kind = kind
        self.surah = surah
        self.words = words
    }
}

/// One printed word — or one āyah-end medallion, which the print sets as a word like any other.
public struct MushafWord: Sendable, Equatable {
    /// Which āyah this word belongs to, so a span can be found on the page without reading text.
    public let ayahID: Int

    /// Its 1-based order within the āyah, as a Selection's word bounds count it; the medallion is last.
    public let position: Int

    /// Whether this is the āyah-end medallion rather than a word. It is told by being last: the source types one as a
    /// word.
    public let isAyahEnd: Bool

    /// The QCF V2 glyph code.
    public let glyph: String

    /// The glyph codes the print sets apart, as a rubʿ sign stands before its word: the page faces have no space to
    /// draw.
    public let pieces: [String]

    /// `text_uthmani`, byte-for-byte.
    public let text: String

    public init(ayahID: Int, position: Int, isAyahEnd: Bool, glyph: String, text: String) {
        self.ayahID = ayahID
        self.position = position
        self.isAyahEnd = isAyahEnd
        pieces = glyph.split(separator: "\u{0020}").map(String.init)
        self.glyph = pieces.joined()
        self.text = text
    }
}
