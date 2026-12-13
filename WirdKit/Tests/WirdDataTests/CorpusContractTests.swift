import Foundation
import GRDB
import Testing
import WirdData
import WirdDomain

struct CorpusContractTests {
    /// How many there are is checked where the corpus is built.
    @Test func theBuiltCorpusShipsEveryProgramAndPracticeInTheBooksOrder() throws {
        let programs = try RepoArtifacts.reader().programs()
        var readOnly = Configuration()
        readOnly.readonly = true
        let chapters = try DatabaseQueue(path: RepoArtifacts.corpusURL.path, configuration: readOnly).read { database in
            try Dictionary(uniqueKeysWithValues: Row.fetchAll(
                database, sql: "SELECT id, book_item FROM program WHERE book_item IS NOT NULL"
            ).map { ($0["id"] as Int, $0["book_item"] as Int) })
        }
        #expect(programs.contains(where: \.isUntimed) && !programs.allSatisfy(\.isUntimed))
        #expect(programs.allSatisfy { !$0.practices.isEmpty })
        #expect(Set(programs.map(\.id)).count == programs.count)
        for programs in Dictionary(grouping: programs, by: \.collectionID).values {
            #expect(programs.map(\.position) == Array(1 ... programs.count))
            // A Program added later has an id after all others, so the book's own number gives its place.
            let places = programs.compactMap(\.id.shippedID).map { (chapters[$0] ?? $0 / 100) * 100 + $0 % 100 }
            #expect(places == places.sorted(), "the corpus's positions do not follow the book's chapter order")
        }
    }

    @Test func theCorpusNamesItsCollections() throws {
        let arabic = try RepoArtifacts.reader(language: .arabic).collections()
        let english = try RepoArtifacts.reader(language: .english).collections()
        #expect(!arabic.isEmpty)
        #expect(arabic.map(\.id) == english.map(\.id))

        for (arabic, english) in zip(arabic, english) {
            let arabicBytes = try Array(#require(arabic.arabicName).utf8)
            let englishBytes = try Array(#require(english.arabicName).utf8)
            #expect(!arabicBytes.isEmpty)
            #expect(arabicBytes == englishBytes)
            #expect(arabic.latinName == nil)
            #expect(english.latinName?.isEmpty == false)
            for identity in [arabic, english] {
                #expect(identity.author?.isEmpty == false)
                #expect(identity.colour.flatMap(CollectionColour.init) != nil)
            }
        }
    }

    @Test func everyReachableTranslationIsTheOtherVoice() throws {
        let reader = try RepoArtifacts.reader(language: .arabic, translation: .english)
        var checked = 0

        for practice in try reader.programs().flatMap(\.practices) {
            guard case let .dhikr(dhikrID) = practice.selection,
                  let text = try reader.dhikr(id: dhikrID),
                  let translation = text.translation else { continue }
            checked += 1

            #expect(
                !translation.isEmpty,
                "dhikr \(dhikrID) carries an empty translation row — the slot would draw blank rather than absent"
            )
            #expect(
                translation != text.arabic,
                "dhikr \(dhikrID)'s translation is its own Arabic — the reader would print one voice twice"
            )
            #expect(
                translation.contains { $0.isASCII && $0.isLetter },
                "dhikr \(dhikrID)'s translation carries no Latin letter — Arabic filed in the translation slot"
            )
        }

        #expect(checked > 50, "only \(checked) of the shipped Practices resolved a translation to check")
    }

    @Test(.needsQuran) func noTranslatedAyahReachesTheReaderCarryingMarkup() throws {
        let reader = try RepoArtifacts.reader(language: .arabic, translation: .english)
        let whole = try #require(
            try reader.quranTranslation(for: .quranJuzRange(startJuzID: 1, count: 30)),
            "the shipped corpus resolved no English translation for the whole muṣḥaf"
        )

        #expect(
            whole.lines.count == 6236,
            "the sweep read \(whole.lines.count) āyāt — a short sweep proves the reader over less than the corpus"
        )

        let marked = whole.lines.filter { $0.contains("<") }
        #expect(
            marked.isEmpty,
            """
            \(marked.count) translated āyāt reach the reader carrying upstream markup, the first being \
            "\(marked.first?.prefix(90) ?? "")". No footnote text ships, so the marker resolves to nothing \
            the app can open and prints as literal characters in the reader and the notification expansion alike
            """
        )
    }

    @Test(.needsQuran) func theBuiltCorpusNamesEveryCorpusInBothLanguages() throws {
        let corpora = try RepoArtifacts.reader().corpusInfo().corpora
        var checked = 0

        for source in CorpusSource.inTheCorpus {
            let identity = try #require(
                corpora[source],
                "the built corpus has no `corpus` row for \(source.rawValue). \(CorpusSource.corpusExclusion)"
            )
            #expect(!identity.name.isEmpty, "the \(source.rawValue) corpus row names it with an empty string")
            let arabic = try #require(
                identity.arabicName,
                "the \(source.rawValue) corpus has no `name_ar` — an Arabic UI would print its base-language name"
            )
            #expect(arabic.isArabicScript, "\(source.rawValue)'s `name_ar` carries no Arabic script")
            checked += 1
        }
        #expect(checked > 0, "no corpus was swept — every case is excluded from the corpus, which cannot be right")
    }

    @Test(.needsQuran) func spansComeBackInMushafOrder() throws {
        let quls = try RepoArtifacts.reader().quranSpan(for: .quranSurahRange(startSurahID: 112, count: 3))
        #expect(quls.ayat.count == 15)
        #expect(quls.ayat.first?.verseKey == "112:1")
        #expect(quls.ayat.last?.verseKey == "114:6")
        #expect(quls.ayat.map(\.id) == quls.ayat.map(\.id).sorted())
    }

    @Test(.needsQuran) func theAyahNumberArrivesInsideTheDisplayColumn() throws {
        let span = try RepoArtifacts.reader().quranSpan(for: .quranSurah(surahID: 112))
        #expect(!span.ayat.isEmpty)
        for ayah in span.ayat {
            #expect(ayah.displayText.unicodeScalars.contains { arabicIndicDigits.contains($0) })
            #expect(!ayah.displayText.unicodeScalars.contains("\u{06DD}"))
        }
    }

    @Test(.needsQuran) func theAyahNumberSeparatorIsNoBreakSpaceExceptAt272() throws {
        let reader = try RepoArtifacts.reader()

        let anomalous = try #require(reader.quranSpan(for: .quranAyah(ayahID: 2072)).ayat.first)
        #expect(anomalous.verseKey == "2:72")
        #expect(separatorBeforeTheAyahNumber(of: anomalous.displayText) == " ")

        let regular = try #require(reader.quranSpan(for: .quranAyah(ayahID: 2071)).ayat.first)
        #expect(separatorBeforeTheAyahNumber(of: regular.displayText) == "\u{00A0}")
    }

    @Test(.needsQuran) func everyPageCarriesTheLayoutsLineCount() throws {
        let reader = try RepoArtifacts.reader()
        var wrong: [String] = []

        for number in 1 ... 604 {
            let page = try #require(try reader.mushafPage(number))
            let expected = number <= 2 ? 8 : 15
            if page.lines.count != expected {
                wrong.append("page \(number): \(page.lines.count)")
            }
            if page.lines.map(\.number) != Array(1 ... expected) {
                wrong.append("page \(number) lines out of order")
            }
        }
        #expect(wrong.isEmpty, "\(wrong.prefix(10))")
    }

    @Test(.needsQuran) func everyAyahIsPrintedOnExactlyOnePage() throws {
        let reader = try RepoArtifacts.reader()
        var seen: Set<Int> = []
        var duplicated: [Int] = []

        for number in 1 ... 604 {
            let page = try #require(try reader.mushafPage(number))
            for ayah in page.ayat where !seen.insert(ayah.id).inserted {
                duplicated.append(ayah.id)
            }
            let onPage = Set(page.lines.flatMap(\.words).map(\.ayahID))
            #expect(
                onPage.isSubset(of: Set(page.ayat.map(\.id))),
                "page \(number) prints a word of an āyah it does not carry"
            )
        }

        #expect(seen.count == 6236)
        #expect(duplicated.isEmpty, "\(duplicated.prefix(10))")
    }

    @Test(.needsQuran) func headerAndBasmalaLinesCarryTheirSurahAndNoWords() throws {
        let reader = try RepoArtifacts.reader()
        var headers = 0
        var basmalas = 0

        for number in 1 ... 604 {
            for line in try #require(try reader.mushafPage(number)).lines {
                switch line.kind {
                case .surahName:
                    headers += 1
                    #expect(line.surah != nil, "page \(number) line \(line.number) heads no surah")
                    #expect(line.words.isEmpty)
                case .basmala:
                    basmalas += 1
                    #expect(line.words.isEmpty)
                case .ayah:
                    #expect(line.surah == nil)
                }
            }
        }

        #expect(headers == 114)
        #expect(basmalas == 112)
    }

    @Test(.needsQuran) func everyShippedSpanOpensOnItsOwnFirstAyahsPage() throws {
        let reader = try RepoArtifacts.reader()
        var pagesByAyah: [Int: Int] = [:]
        for number in 1 ... 604 {
            for ayah in try #require(try reader.mushafPage(number)).ayat {
                pagesByAyah[ayah.id] = number
            }
        }

        for ayahID in pagesByAyah.keys {
            #expect(try reader.openingPage(for: .quranAyah(ayahID: ayahID)) == pagesByAyah[ayahID])
        }

        for practice in try reader.programs().flatMap(\.practices) {
            guard practice.selection.corpus == .quran else { continue }
            let first = try #require(try reader.quranSpan(for: practice.selection).ayat.first)
            #expect(
                try reader.openingPage(for: practice.selection) == pagesByAyah[first.id],
                "Practice \(practice.id.identifierToken) opens away from \(first.verseKey)"
            )
        }
    }

    @Test func aDhikrSelectionThrowsFromBothQuranReads() throws {
        let reader = try RepoArtifacts.reader()
        #expect(throws: CorpusReader.ReaderError.self) {
            try reader.quranSpan(for: .dhikr(dhikrID: 15))
        }
        #expect(throws: CorpusReader.ReaderError.self) {
            try reader.openingPage(for: .dhikr(dhikrID: 15))
        }
        #expect(throws: CorpusReader.ReaderError.self) {
            try reader.quranTranslation(for: .dhikr(dhikrID: 15))
        }
    }

    @Test(.needsQuran) func aSpanCarriesTheBundledEnglishTranslation() throws {
        let translated = try #require(
            try RepoArtifacts.reader(translation: .english)
                .quranTranslation(for: .quranAyah(ayahID: LanguageSpecimen.ayahID))
        )
        #expect(translated.lines.count == 1)
        #expect(translated.attribution == "Saheeh International")
        #expect(translated.text.contains("languages"))
    }

    @Test(.needsQuran) func aTranslationCoversTheSameAyatAsItsSpan() throws {
        let reader = try RepoArtifacts.reader(translation: .english)
        let selection = Selection.quranSurahRange(startSurahID: 112, count: 3)

        let span = try reader.quranSpan(for: selection)
        let translated = try #require(try reader.quranTranslation(for: selection))
        #expect(translated.lines.count == span.ayat.count)
    }

    @Test func aLanguageNoResourceCarriesReadsAsNoTranslation() throws {
        #expect(try RepoArtifacts.reader(translation: .arabic)
            .quranTranslation(for: .quranAyah(ayahID: LanguageSpecimen.ayahID)) == nil)
    }
}

private enum LanguageSpecimen {
    static let ayahID = 30022
}

private let arabicIndicDigits = Unicode.Scalar("\u{0660}") ... Unicode.Scalar("\u{0669}")

private func separatorBeforeTheAyahNumber(of text: String) -> Character? {
    text.reversed()
        .drop { $0.unicodeScalars.allSatisfy { arabicIndicDigits.contains($0) } }
        .first
}

private extension CorpusSource {
    static var inTheCorpus: [CorpusSource] {
        allCases.filter {
            switch $0 {
            case .quran, .dhikr, .hadith: true
            case .notes: false
            }
        }
    }

    static let corpusExclusion = """
    Only Notes is exempt: it is the corpus the reader authors into the user store, so the built corpus \
    carries no row for it and never will. Every other case belongs in the sweep.
    """
}

private extension String {
    var isArabicScript: Bool {
        unicodeScalars.contains { scalar in
            (0x0600 ... 0x06FF).contains(scalar.value)
                || (0x0750 ... 0x077F).contains(scalar.value)
                || (0x08A0 ... 0x08FF).contains(scalar.value)
                || (0xFB50 ... 0xFDFF).contains(scalar.value)
                || (0xFE70 ... 0xFEFF).contains(scalar.value)
        }
    }
}
