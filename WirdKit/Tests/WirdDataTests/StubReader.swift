import WirdDomain

/// A corpus that holds only what a test gives it.
struct StubReader: CorpusReading {
    let language: WirdLanguage = .arabic
    let hasQuran = true
    var surahs: [Int: SurahReference] = [:]
    var ayahs: [Int: AyahReference] = [:]
    var adhkarRows: [Int: DhikrText] = [:]
    var hadithRows: [Int: HadithText] = [:]
    var provenance: DhikrProvenance = .none

    func corpusInfo() throws -> CorpusInfo {
        CorpusInfo(corpusRelease: "", quranEdition: "", dhikrUnits: 0, hadithUnits: 0)
    }

    func programs() throws -> [Program] {
        []
    }

    func collections() throws -> [ShippedCollection] {
        []
    }

    func adhkar() throws -> [DhikrText] {
        []
    }

    func dhikr(id: Int) throws -> DhikrText? {
        adhkarRows[id]
    }

    func hadith(ids: [Int]) throws -> [HadithText] {
        ids.compactMap { hadithRows[$0] }
    }

    func dhikrProvenance(dhikrID _: Int) throws -> DhikrProvenance {
        provenance
    }

    func ayahReference(ayahID: Int) throws -> AyahReference? {
        ayahs[ayahID]
    }

    func surahReference(surahID: Int) throws -> SurahReference? {
        surahs[surahID]
    }

    func surahReferences() throws -> [SurahReference] {
        surahs.values.sorted { $0.id < $1.id }
    }

    func ayahReferences(inSurah surahID: Int) throws -> [AyahReference] {
        ayahs.values.filter { $0.surah.id == surahID }.sorted { $0.id < $1.id }
    }

    func hizbReferences() throws -> [JuzReference] {
        []
    }

    func juzReferences() throws -> [JuzReference] {
        []
    }

    func mushafPlace(ayahID _: Int) throws -> MushafPlace? {
        nil
    }

    func mushafPlace(onPage _: Int) throws -> MushafPlace? {
        nil
    }

    func mushafSurahs() throws -> [MushafSurah] {
        []
    }

    func mushafQuarters() throws -> [MushafQuarter] {
        []
    }

    func searchedAyat() throws -> [SearchedAyah] {
        []
    }

    func sharedRange(of _: Selection, by share: Share) throws -> SharedRange {
        SharedRange(amount: share.amount, ayat: [])
    }

    func quranSpan(for _: Selection) throws -> QuranSpanText {
        QuranSpanText(ayat: [])
    }

    func mushafPage(_: Int) throws -> MushafPage? {
        nil
    }

    func openingPage(for _: Selection) throws -> Int? {
        nil
    }

    func mushafExtent(for _: Selection) throws -> MushafExtent? {
        nil
    }

    func quranTranslation(for _: Selection) throws -> QuranTranslation? {
        nil
    }
}
