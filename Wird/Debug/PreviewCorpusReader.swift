import Foundation
import WirdData
import WirdDomain

#if DEBUG
    /// A corpus of one Program and no sacred text, for what needs none.
    struct PreviewCorpusReader: CorpusReading {
        let language: WirdLanguage
        let hasQuran = true

        var translation: WirdLanguage?
        /// Whether its sūrahs cannot be read now.
        var losesSurahs: @Sendable () -> Bool = { false }
        /// Called before a dhikr is read, which it can make fail.
        var readsDhikr: @Sendable () throws -> Void = {}

        func corpusInfo() throws -> CorpusInfo {
            CorpusInfo(
                corpusRelease: "preview",
                quranEdition: "Madinah muṣḥaf, 1421H",
                dhikrUnits: 231,
                hadithUnits: 250,
                corpora: [
                    .quran: CorpusIdentity(source: .quran, name: "The Qur'an", arabicName: "—"),
                    .dhikr: CorpusIdentity(source: .dhikr, name: "Adhkar", arabicName: "—"),
                    .hadith: CorpusIdentity(source: .hadith, name: "Hadith", arabicName: "—"),
                ]
            )
        }

        func collections() throws -> [ShippedCollection] {
            [ShippedCollection(id: 1, name: "Preview Collection", arabicName: "—")]
        }

        func programs() throws -> [Program] {
            [
                Program(
                    id: .shipped(101), position: 1, name: "Waking", arabicName: "—", collectionID: 1,
                    schedule: Schedule(
                        resets: .daily,
                        daily: DailyWindow(
                            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0),
                            until: AnchoredTime(anchor: .sunrise, offsetMinutes: 0)
                        )
                    ),
                    practices: []
                ),
            ]
        }

        func adhkar() throws -> [DhikrText] {
            []
        }

        func dhikr(id: Int) throws -> DhikrText? {
            try readsDhikr()
            return DhikrText(id: id, arabic: "—", translation: translation == nil ? nil : "Preview translation")
        }

        func hadith(ids: [Int]) throws -> [HadithText] {
            ids.map { HadithText(id: $0, matn: "—", reference: "Preview reference \($0)") }
        }

        func dhikrProvenance(dhikrID _: Int) throws -> DhikrProvenance {
            .none
        }

        func ayahReference(ayahID: Int) throws -> AyahReference? {
            AyahReference(
                id: ayahID,
                surah: SurahReference(id: 2, arabicName: "—", nameSimple: "Al-Baqarah", ayahCount: 286),
                ayahInSurah: 255,
                verseKey: "2:255"
            )
        }

        func surahReference(surahID: Int) throws -> SurahReference? {
            SurahReference(id: surahID, arabicName: "—", nameSimple: "Al-Baqarah", ayahCount: 286)
        }

        func surahReferences() throws -> [SurahReference] {
            (1 ... 3).map { SurahReference(id: $0, arabicName: "—", nameSimple: "Surah \($0)", ayahCount: 7) }
        }

        func ayahReferences(inSurah surahID: Int) throws -> [AyahReference] {
            guard let surah = try surahReference(surahID: surahID) else { return [] }
            return (1 ... 7).map {
                AyahReference(
                    id: surahID * 1000 + $0, surah: surah,
                    ayahInSurah: $0, verseKey: "\(surahID):\($0)"
                )
            }
        }

        func hizbReferences() throws -> [JuzReference] {
            []
        }

        func juzReferences() throws -> [JuzReference] {
            guard let first = try ayahReferences(inSurah: 1).first,
                  let last = try ayahReferences(inSurah: 3).last
            else { return [] }
            return [JuzReference(id: 1, first: first, last: last)]
        }

        func mushafPlace(ayahID: Int) throws -> MushafPlace? {
            try ayahReference(ayahID: ayahID).map { MushafPlace(ayah: $0, page: 42, juz: 3) }
        }

        func mushafPlace(onPage page: Int) throws -> MushafPlace? {
            try ayahReference(ayahID: 2255).map { MushafPlace(ayah: $0, page: page, juz: 3) }
        }

        func mushafSurahs() throws -> [MushafSurah] {
            guard !losesSurahs() else { throw CocoaError(.fileReadCorruptFile) }
            return try surahReferences().compactMap { surah in
                try ayahReferences(inSurah: surah.id).first.map {
                    MushafSurah(start: MushafPlace(ayah: $0, page: surah.id, juz: 1))
                }
            }
        }

        func searchedAyat() throws -> [SearchedAyah] {
            []
        }

        func mushafQuarters() throws -> [MushafQuarter] {
            try mushafSurahs().map {
                MushafQuarter(id: $0.id, start: $0.start, arabic: "—", translation: translation.map { _ in
                    "Preview translation."
                })
            }
        }

        func sharedRange(of _: Selection, by share: Share) throws -> SharedRange {
            SharedRange(amount: share.amount, ayat: (1 ... 7).map { .init(id: 1000 + $0, unit: $0) })
        }

        func quranSpan(for _: Selection) throws -> QuranSpanText {
            QuranSpanText(ayat: [
                AyahText(id: 2255, verseKey: "2:255", ayahInSurah: 255, displayText: "—", canonicalText: "—"),
            ])
        }

        func mushafPage(_ page: Int) throws -> MushafPage? {
            Mushaf.pages.contains(page) ? MushafPage(number: page, lines: [], ayat: []) : nil
        }

        func openingPage(for _: Selection) throws -> Int? {
            42
        }

        func mushafExtent(for _: Selection) throws -> MushafExtent? {
            nil
        }

        func quranTranslation(for _: Selection) throws -> QuranTranslation? {
            guard translation != nil else { return nil }
            return QuranTranslation(attribution: "Preview resource", lines: ["Preview translation."])
        }
    }
#endif
