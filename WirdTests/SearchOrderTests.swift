import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What a search finds, and the order it stands in: the Qurʾān leads, then the adhkār, then the reader's Notes.
@Suite(.needsQuran)
@MainActor
struct SearchOrderTests {
    private let mine = NoteText(id: UUID(), title: "Friday", body: "Ask for mercy")
    private let evening = OwnCollection(id: .own(UUID()), name: "Mercy in the Evening", summary: nil, position: 0)

    @Test func theQuranLeadsTheTextsThenTheAdhkarThenTheNotes() async {
        let found = await find("mercy")

        #expect(found.kinds(in: .all) == [.programs, .quran, .adhkar, .notes])
        #expect(found.kinds(in: .texts) == [.quran, .adhkar, .notes])
        #expect(found.kinds(in: .programs) == [.programs])
        #expect(found.notes == [mine])
        #expect(found.adhkar.map(\.id) == found.adhkar.map(\.id).sorted(), "the adhkar left the book's order")
        #expect(found.ayat.map(\.id) == found.ayat.map(\.id).sorted(), "the āyāt left the muṣḥaf's order")
    }

    @Test func theLibraryShowsTheNotesAfterTheProgramsAndLeavesTheQuranToItsTab() async {
        let found = await find("mercy", leavingTheQuran: true)
        #expect(found.kinds(in: .library) == [.programs, .notes, .adhkar])
        #expect(found.count(of: .quran) == 0)

        let kursi = await find("2:255")
        #expect(!kursi.programs.isEmpty, "the Programs that hold Āyat al-Kursī")
        #expect(await find("2:255", leavingTheQuran: true).programs.map(\.id) == kursi.programs.map(\.id))
        #expect(await find("2:300", leavingTheQuran: true).missing == nil, "an āyah a sūrah lacks is the Qurʾān tab's")

        #expect(await find("elephant", leavingTheQuran: true).isEmpty, "a word the Qurʾān alone says")
        #expect(await find("elephamt").nearest?.lowercased() == "elephant")
        #expect(await find("elephamt", leavingTheQuran: true).nearest == nil, "no word it won't find")
    }

    @Test func aCollectionOfTheReadersOwnIsFoundByItsNameAndLeadsThePrograms() async {
        let found = await find("evening")

        #expect(found.collections == [evening])
        #expect(found.inPrograms.first?.id == evening.id)
        #expect(found.count(of: .programs) == found.programs.count + 1)
        #expect(await find("rain").collections.isEmpty)
    }

    @Test func whatWasFoundIsSaidKindByKindAndWhatWasNotAsThePageSaysIt() async {
        let locale = Locale(identifier: "en")
        var found = await find("mercy")
        found.programs = []
        found.adhkar = []
        found.ayat = Array(found.ayat.prefix(2))
        #expect(found.said(in: .all, locale: locale) == "1 Program, 2 in the Qur’an, 1 Note")
        #expect(found.said(in: .texts, locale: locale) == "2 in the Qur’an, 1 Note")
        found.collections = []
        #expect(found.said(in: .programs, locale: locale) == "No Results for “mercy”")

        #expect(await find("112:9").said(in: .all, locale: locale) == "No Āyah 112:9, Al-Ikhlas has 4 āyāt.")
        #expect(
            await find("mercyy").said(in: .all, locale: locale)
                == "No Results for “mercyy”, Did you mean “mercy”?"
        )
        #expect(
            await find("xyzw").said(in: .all, locale: locale)
                == "No Results for “xyzw”, Check the spelling, or try another word."
        )
    }

    /// The word is copied from a text with its marks: as it is searched, an Arabic word may be misspelled.
    @Test func theNearestWordIsWrittenAsTheTextsWriteItAndFindsThem() async throws {
        let texts = await AppModels.bundledPreview(language: .english).search.prepare()
        let words = texts.adhkar.flatMap { $0.dhikr.arabic.split { !$0.isLetter } }
        let word = try #require(words.first { $0.unicodeScalars.contains("\u{0629}") && $0.count > 5 })
        let key = SearchText.wordsKey(String(word))

        let found = await find(key + "\u{0630}")
        let nearest = try #require(found.nearest)

        #expect(SearchText.key(nearest) == key)
        #expect(nearest != key, "the key itself is offered")
        #expect(texts.adhkar.contains { $0.words.contains(nearest) } || texts.quran.ayat.contains {
            $0.arabic.contains(nearest)
        })
        #expect(await find(nearest).isEmpty == false)
    }

    @Test func aSurahNamedComesBeforeThePrograms() async {
        let found = await find("Mulk")

        #expect(found.places.map(\.id) == ["s67"])
        #expect(found.kinds(in: .all).prefix(2) == [.quran, .programs])
        #expect(found.kinds(in: .texts).first == .quran)
        #expect(found.programs.contains { $0.id == .shipped(2801) }, "Before Sleep reads al-Mulk")
    }

    @Test func aKindThatFoundNothingIsLeftOut() async {
        var found = await find("mercy")
        found.ayat = []
        found.programs = []
        found.collections = []

        #expect(found.kinds(in: .all) == [.adhkar, .notes])
        #expect(found.kinds(in: .programs).isEmpty)
        #expect(SearchFound().isEmpty)
    }

    @Test func aBareNumberNamesEveryPartSoNumberedAndNoText() async {
        let found = await find("30")

        #expect(found.places.map(\.id) == ["s30", "j30", "h30", "p30"])
        #expect(found.ayat.isEmpty && found.adhkar.isEmpty && found.notes.isEmpty)
    }

    @Test func anAyahIsFoundByItsNumberAndOneTheSurahLacksIsSaidWithItsLast() async {
        let kursi = await find("2:255")
        #expect(kursi.places.map(\.id) == ["a2255"] && kursi.missing == nil)

        let none = await find("112:9")
        #expect(none.missing?.surah.id == 112 && none.missing?.ayah == 9)
        #expect(none.places.map(\.id) == ["a112004"])
    }

    @Test func theNearestWordIsOfferedOnlyWhereNothingWasFound() async {
        #expect(await find("mercy").nearest == nil)
        let found = await find("mercyy")
        #expect(found.isEmpty && found.nearest == "mercy")
    }

    @Test func underItsHeadingAKindShowsThreeAndEveryPlaceNamed() async {
        let found = await find("30")

        #expect(found.shown(of: .quran, in: .all) == 7)
        #expect(found.shown(of: .adhkar, in: .all) == 3)
        #expect(found.shown(of: .programs, in: .all) == 3)
        #expect(found.shown(of: .programs, in: .programs) == .max)
    }

    private func find(_ typed: String, leavingTheQuran: Bool = false) async -> SearchFound {
        let app = AppModels.bundledPreview(language: .english)
        let sources = await SearchSources(
            texts: app.search.prepare(), parts: app.corpus.parts, collections: [evening],
            programs: app.stores.library.programs,
            notes: [NoteText(id: UUID(), title: "", body: "Another"), mine], leavesTheQuran: leavingTheQuran
        )
        return await sources.found(typed)
    }
}
