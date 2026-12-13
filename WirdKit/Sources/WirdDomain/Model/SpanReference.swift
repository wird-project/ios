/// What a span is made of, as numbers the views format.
public enum SpanReference: Equatable, Sendable {
    /// One āyah.
    case ayah(verseKey: String)

    /// A range of āyāt, within one surah or across several.
    case ayahRange(from: String, through: String, withinSurah: Bool)

    /// One whole sūrah.
    case surah(id: Int, ayahCount: Int)

    /// A range of two or more surahs.
    case surahRange(from: Int, through: Int)

    /// One juzʾ, or a run of them.
    case juz(from: Int, through: Int)

    /// One ḥizb, or a run of them.
    case hizb(from: Int, through: Int)
}
