import Foundation

/// The corpus and the Qurʾān, as the app reads them.
public protocol CorpusReading: Sendable {
    /// The language of the corpus's own rows.
    var language: WirdLanguage { get }

    /// Whether there is a Qurʾān to read. Until then what is asked of it throws, and the corpus is read as ever.
    var hasQuran: Bool { get }

    /// The corpus's versions, counts and names.
    func corpusInfo() throws -> CorpusInfo

    /// The corpus's Collections, in their order.
    func collections() throws -> [ShippedCollection]

    /// In each Collection's order, the Collections in theirs.
    func programs() throws -> [Program]

    /// One dhikr's Arabic and, where they are available, its translation and transliteration.
    func dhikr(id: Int) throws -> DhikrText?
    /// Every dhikr, in the order of its book.
    func adhkar() throws -> [DhikrText]

    /// In the id order requested; ids with no row are dropped.
    func hadith(ids: [Int]) throws -> [HadithText]

    /// A dhikr's note and its ordered citations.
    func dhikrProvenance(dhikrID: Int) throws -> DhikrProvenance

    /// Labels a span; never reads its text.
    func ayahReference(ayahID: Int) throws -> AyahReference?

    /// Labels a span; never reads its text.
    func surahReference(surahID: Int) throws -> SurahReference?

    /// Every surah, in muṣḥaf order, for a reader choosing one.
    func surahReferences() throws -> [SurahReference]

    /// One surah's āyāt, in muṣḥaf order, for a reader choosing the ends of a range.
    func ayahReferences(inSurah surahID: Int) throws -> [AyahReference]

    /// Every juzʾ, in muṣḥaf order, for a reader choosing one.
    func juzReferences() throws -> [JuzReference]
    /// Every ḥizb, in muṣḥaf order.
    func hizbReferences() throws -> [JuzReference]

    /// Where an āyah stands in the print.
    func mushafPlace(ayahID: Int) throws -> MushafPlace?

    /// The place a page begins with: its first āyah, which every page begins whole.
    func mushafPlace(onPage page: Int) throws -> MushafPlace?

    /// Every surah with where it begins, in muṣḥaf order.
    func mushafSurahs() throws -> [MushafSurah]

    /// The 240 quarters, in muṣḥaf order.
    func mushafQuarters() throws -> [MushafQuarter]

    /// Every āyah in muṣḥaf order, with its translation where the Qurʾān's file holds one.
    func searchedAyat() throws -> [SearchedAyah]

    /// A Qurʾān range cut by its share.
    func sharedRange(of selection: Selection, by share: Share) throws -> SharedRange

    /// The span's āyāt, in muṣḥaf order.
    func quranSpan(for selection: Selection) throws -> QuranSpanText

    /// One printed page of the muṣḥaf, or `nil` outside 1…604.
    func mushafPage(_ page: Int) throws -> MushafPage?

    /// The bundled curated translation for a span, in muṣḥaf order.
    func quranTranslation(for selection: Selection) throws -> QuranTranslation?

    /// The printed page a span opens on: the page its first āyah is printed on.
    func openingPage(for selection: Selection) throws -> Int?

    /// How much of the muṣḥaf a span fills, or `nil` for an empty one.
    func mushafExtent(for selection: Selection) throws -> MushafExtent?
}
