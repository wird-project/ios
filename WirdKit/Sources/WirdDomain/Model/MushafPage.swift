import Foundation

/// One printed page of the muṣḥaf, as the 1421H Madinah layout sets it.
public struct MushafPage: Sendable, Equatable {
    /// 1…604.
    public let number: Int

    /// In printed order — 15 lines, or 8 on pages 1 and 2.
    public let lines: [MushafLine]

    /// The page's āyāt whole, in muṣḥaf order.
    public let ayat: [AyahText]

    public init(number: Int, lines: [MushafLine], ayat: [AyahText]) {
        self.number = number
        self.lines = lines
        self.ayat = ayat
    }

    /// The copy path every other reading surface already uses, unchanged.
    public var span: QuranSpanText {
        QuranSpanText(ayat: ayat)
    }
}
