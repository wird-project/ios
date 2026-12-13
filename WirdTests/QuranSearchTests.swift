import Foundation
import Testing
@testable import Wird
import WirdData
import WirdDomain

@Suite(.needsQuran)
struct QuranSearchTests {
    private let search: QuranSearch
    /// Āyat al-Kursī's words as the print gives them, so that no Arabic is typed here.
    private let throne: [MushafWord]

    init() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        search = try QuranSearch(ayat: reader.searchedAyat(), surahs: reader.mushafSurahs())
        throne = try #require(try reader.mushafPage(42)).lines.flatMap(\.words).filter { $0.ayahID == 2255 }
    }

    @Test func aBareNumberIsASurahAJuzAHizbAndAPage() throws {
        let twenty = try #require(search.find("20").numbered)
        #expect(twenty.surah?.id == 20 && twenty.juz == 20 && twenty.hizb == 20 && twenty.page == 20)
        let late = try #require(search.find("\u{0663}\u{0660}\u{0660}").numbered)
        #expect(late.surah == nil && late.juz == nil && late.hizb == nil && late.page == 300)
        #expect(search.find("605").numbered?.isEmpty == true && search.find("0").numbered?.isEmpty == true)
        let persian = try #require(search.find("\u{06F2}\u{06F0}").numbered)
        #expect(persian.surah?.id == 20 && persian.page == 20)
    }

    @Test func aNumberAfterAKindIsOfThatKindAlone() throws {
        let juz = try #require(search.find("juzʾ 5").numbered)
        #expect(juz.juz == 5 && juz.surah == nil && juz.hizb == nil && juz.page == nil)
        let page = try #require(search.find("Page 20").numbered)
        #expect(page.page == 20 && page.surah == nil && page.juz == nil)
        #expect(search.find("ḥizb 60").numbered?.hizb == 60)
        #expect(search.find("surah 18").numbered?.surah?.id == 18)
        #expect(search.find("juz 31").numbered?.isEmpty == true)
        #expect(search.find("rain 5").numbered == nil)
    }

    @Test func aPartIsFoundByItsNumberItsKindOrItsAyah() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let (juz, hizb) = try (reader.juzReferences(), reader.hizbReferences())
        let twenty = search.parts("20", juz: juz, hizb: hizb)
        #expect(twenty.surahs.map(\.id) == [20] && twenty.juz.map(\.id) == [20] && twenty.hizb.map(\.id) == [20])
        let thirty = search.parts("juzʾ 30", juz: juz, hizb: hizb)
        #expect(thirty.juz.map(\.id) == [30] && thirty.surahs.isEmpty && thirty.hizb.isEmpty)
        #expect(search.parts("Ḥizb 60", juz: juz, hizb: hizb).hizb.map(\.id) == [60])
        #expect(search.parts("juz 31", juz: juz, hizb: hizb).isEmpty)
        #expect(search.parts(" 2:255 ", juz: juz, hizb: hizb).hits.map(\.id) == [2255])
        #expect(search.parts("\u{0662}:\u{0662}\u{0665}\u{0665}", juz: juz, hizb: hizb).hits.map(\.id) == [2255])
        #expect(search.parts("khatma", juz: juz, hizb: hizb).isEmpty)
    }

    @Test func oneLetterFindsNamesAfterTheirArticleAndNoText() {
        let found = search.find("k")
        #expect(Set([18, 108, 109]).isSubset(of: Set(found.surahs.map(\.id))))
        #expect(found.hits == nil)
    }

    @Test func wordsAreFoundInTheTranslationOrTheArabicAsTyped() throws {
        let rain = try #require(search.find("rain").hits)
        #expect(!rain.isEmpty && rain.allSatisfy {
            !$0.isArabic && !SearchText.marks(in: $0.text, for: "rain").isEmpty
        })
        #expect(!rain.contains { $0.id == 2195 })
        #expect(search.find("rain").surahs.isEmpty)
        #expect(search.find("rainn").hits?.isEmpty == true)

        let kursi = try #require(throne.first { $0.position == 42 })
        let typed = String(SearchText.key(kursi.text).prefix(4))
        let found = try #require(search.find(typed).hits?.first { $0.id == 2255 })
        #expect(found.isArabic)
        #expect(SearchText.marks(in: found.text, for: typed).count == 1)
    }

    /// «الكتاب» and «الصلاة» as one types them: the print writes their alef small, «ٱلْكِتَـٰبُ» and «ٱلصَّلَوٰةَ».
    @Test func anAlefThePrintWritesSmallIsFoundTypedInFull() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let words = try #require(try reader.mushafPage(2)).lines.flatMap(\.words)
        for (ayah, position) in [(2002, 2), (2003, 5)] {
            let word = try #require(words.first { $0.ayahID == ayah && $0.position == position }).text
            let scalars = Array(word.unicodeScalars)
            let typed = String(String.UnicodeScalarView(scalars.indices.compactMap { index -> Unicode.Scalar? in
                if scalars[index] == "\u{0670}" {
                    return "\u{0627}"
                }
                if scalars[index] == "\u{0648}", scalars.indices.contains(index + 1), scalars[index + 1] == "\u{0670}" {
                    return nil
                }
                return scalars[index]
            }))
            #expect(search.find(typed).hits?.contains { $0.id == ayah } == true, "\(ayah)")
            #expect(SearchText.says(word, typed))
        }
        #expect(search.find("rain").hits?.count == 50)
    }

    @Test func theKeyFoldsTheTwoScriptsOfThePrintAlike() throws {
        let ayah = try #require(search.ayat.first { $0.place.id == 2255 })
        #expect(throne.filter { !$0.isAyahEnd }.allSatisfy {
            SearchText.key(ayah.arabic).contains(SearchText.key($0.text))
        })
        #expect(SearchText.key("Allāh") == "allah")
    }

    @Test func anAyahIsFoundByItsSurahsNumberOrNameAndItsOwnNumber() throws {
        let baqarah = try #require(search.surahs.first { $0.id == 2 })
        let arabic = "\(baqarah.surah.arabicName) \u{0662}\u{0665}\u{0665}"
        for typed in [
            "2:255",
            " 2 : 255 ",
            "\u{0662}:\u{0662}\u{0665}\u{0665}",
            "Al-Baqarah 255",
            "al baqarah 255",
            "baqarah 255",
            arabic,
        ] {
            let found = try #require(search.asked(typed), "\(typed)")
            #expect(found.place.id == 2255 && !found.isMissing, "\(typed)")
        }
        let none = try #require(search.asked("2:300"))
        #expect(none.isMissing && none.ayah == 300 && none.place.id == 2286)
        #expect(search.asked("al-Mulk 3")?.surah.id == 67)
        for typed in ["Bukhari 1014", "rain", "255", "2:", "a 2"] {
            #expect(search.asked(typed) == nil, "\(typed)")
        }
    }

    @Test func aProgramHoldsWhatWasFoundAloneOrInWhatHoldsIt() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let kursi = try #require(search.ayat.first { $0.place.id == 2255 }?.place)
        var held = Finds(adhkar: [7], notes: [UUID(uuid: UUID_NULL)])
        try held.insert(kursi, in: MushafParts(surahs: reader.mushafSurahs(), quarters: reader.mushafQuarters()))
        #expect(try reader.programs().filter { $0.holds(Finds(ayat: [2255])) }.count == 8)
        let program = { (selection: Selection) in
            Program(
                id: .shipped(1),
                position: 0,
                name: "p",
                arabicName: nil,
                schedule: nil,
                practices: [Practice(id: .shipped(1), selection: selection, goal: nil, proof: [])]
            )
        }
        for selection in [
            Selection.quranAyah(ayahID: 2255),
            .quranAyahRange(fromAyahID: 2250, toAyahID: 2255),
            .quranSurah(surahID: 2),
            .quranSurahRange(startSurahID: 1, count: 2),
            .quranJuz(juzID: 3),
            .quranJuzRange(startJuzID: 2, count: 2),
            .quranHizb(hizbID: 5),
            .quranHizbRange(startHizbID: 4, count: 2),
            .dhikr(dhikrID: 7),
            .note(noteID: UUID(uuid: UUID_NULL)),
        ] {
            #expect(program(selection).holds(held), "\(selection)")
        }
        for selection in [
            Selection.quranAyahRange(fromAyahID: 2256, toAyahID: 2260),
            .quranSurah(surahID: 3),
            .quranSurahRange(startSurahID: 3, count: 2),
            .quranJuz(juzID: 2),
            .quranJuzRange(
                startJuzID: 1,
                count: 2
            ),
            .quranHizb(hizbID: 6),
            .quranHizbRange(startHizbID: 1, count: 4),
            .dhikr(dhikrID: 8),
            .note(noteID: UUID()),
        ] {
            #expect(!program(selection).holds(held), "\(selection)")
        }
    }

    @Test func aDhikrIsFoundByItsHadithsBookAndNumber() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let first = try #require(try reader.adhkar().first {
            $0.hadithReferences.contains { $0.hasPrefix("Sahih al-Bukhari 6312") }
        })
        let arabic = try #require(first.hadithReferences.first { SearchText.isArabic($0) })
        #expect(KeyedDhikr.cites(arabic, String(arabic.prefix { $0 != "(" })))
        for typed in ["Bukhari 6312", "bukhari 6312", "Sahih al-Bukhari 6312", "al-Bukhari 6312"] {
            #expect(first.hadithReferences.contains { KeyedDhikr.cites($0, typed) }, "\(typed)")
        }
        for typed in ["Bukhari 631", "Muslim 6312", "Bukhari 11", "6312", "Bukhari"] {
            #expect(!first.hadithReferences.contains { KeyedDhikr.cites($0, typed) }, "\(typed)")
        }
        #expect(KeyedDhikr.cites("Musnad Ahmad 17171, 4/ 125", "Ahmad 17171"))
        #expect(!KeyedDhikr.cites("Musnad Ahmad 17171, 4/ 125", "Ahmad 4"))
        #expect(KeyedDhikr.cites("An-Nasa'i, 'Amal al-Yawm wal-Laylah 12, p. 35", "Nasa'i 12"))
        #expect(!KeyedDhikr.cites("An-Nasa'i, 'Amal al-Yawm wal-Laylah 12, p. 35", "Nasa'i 35"))
        #expect(KeyedDhikr.cites("Sahih Muslim 2699 a", "Muslim 2699"))
    }

    @Test func keysKeptOnThePhoneFindWhatNewOnesDo() throws {
        let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        try search.keys.write(to: file)
        let kept = try #require(QuranSearch.Keys(contentsOf: file, count: search.ayat.count))
        let again = QuranSearch(ayat: search.ayat, surahs: search.surahs, keys: kept)
        let word = String(search.ayat[1].arabic.split(separator: " ")[1])
        for typed in ["rain", "mercy", word] {
            #expect(again.find(typed).hits?.map(\.id) == search.find(typed).hits?.map(\.id))
        }
        #expect(QuranSearch.Keys(contentsOf: file, count: search.ayat.count - 1) == nil)
    }

    @Test func aSurahIsFoundHoweverItsNameIsSpelled() {
        let named = [
            ("al fatiha", 1), ("alfatiha", 1), ("surah fatiha", 1), ("faatiha", 1), ("fateha", 1), ("ali imran", 3),
            ("imran", 3), ("ar rahman", 55), ("al rahman", 55), ("ya sin", 36), ("yaseen", 36), ("ta ha", 20),
            ("muminoon", 23), ("ash shams", 91), ("shams", 91),
            ("\u{0633}\u{0648}\u{0631}\u{0629} \u{0627}\u{0644}\u{0641}\u{0627}\u{062A}\u{062D}\u{0629}", 1),
            ("\u{0627}\u{0644}\u{0641}\u{0627}\u{062A}\u{062D}\u{0647}", 1),
        ]
        for (typed, id) in named {
            #expect(search.find(typed).surahs.contains { $0.id == id }, "\(typed)")
        }
    }

    @Test func punctuationAloneFindsNothing() {
        for typed in ["?", "??", "-", "--", "\u{061F}\u{061F}"] {
            let found = search.find(typed)
            #expect(found.surahs.isEmpty && found.hits?.isEmpty == true, "\(typed)")
        }
    }

    @Test func aWordWithAnAynIsFoundWithoutItOnlyTypedWhole() {
        let finds = { (typed: String) in search.find(typed).hits?.contains { $0.id == 2104 } }
        #expect(finds("rain") == false && finds("raina") == true && finds("Rāʿin") == true)
        #expect(search.find("shuay").hits?.isEmpty == true)
        for typed in ["shuayb", "kabah", "imran", "their brother shuayb"] {
            #expect(search.find(typed).hits?.isEmpty == false, "\(typed)")
        }
    }

    @Test func wordsAreFoundWithoutTheirApostrophesHamzaSeatsOrTaMarbuta() {
        for typed in [
            "Quran",
            "Qurʾān",
            "Shuayb",
            "Shu'ayb",
            "\u{0627}\u{0644}\u{0635}\u{0644}\u{0627}\u{0647}",
            "\u{0627}\u{0644}\u{0645}\u{0648}\u{0645}\u{0646}\u{0648}\u{0646}",
        ] {
            #expect(search.find(typed).hits?.isEmpty == false, "\(typed)")
        }
    }
}
