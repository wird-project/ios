import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What the Library's search finds, and the order it stands in: the Programs, then the reader's Notes, then the
/// adhkār. The Qurʾān is its own tab's to search.
@Suite(.needsQuran)
@MainActor
struct SearchOrderTests {
    private let mine = NoteText(id: UUID(), title: "Friday", body: "Ask for mercy")
    private let evening = OwnCollection(id: .own(UUID()), name: "Mercy in the Evening", summary: nil, position: 0)

    @Test func theNotesComeRightAfterTheProgramsAndTheQuranIsLeftToItsTab() async {
        let found = await find("mercy")

        #expect(found.kinds == [.programs, .notes, .adhkar])
        #expect(found.notes == [mine])
        #expect(found.adhkar.map(\.id) == found.adhkar.map(\.id).sorted(), "the adhkar left the book's order")
        #expect(await find("elephant").isEmpty, "a word the Qurʾān alone says")
        #expect(await find("elephamt").nearest == nil, "a word only the Qurʾān says is not offered")
    }

    @Test func anAyahOrASurahNamedGivesTheProgramsThatHoldIt() async {
        #expect(await !find("2:255").programs.isEmpty, "the Programs that hold Āyat al-Kursī")
        #expect(await find("Mulk").programs.contains { $0.id == .shipped(2801) }, "Before Sleep reads al-Mulk")
        #expect(await find("112:9").isEmpty, "an āyah its sūrah lacks")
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
        #expect(found.said(in: locale) == "1 Program, 1 Note")

        #expect(await find("mercyy").said(in: locale) == "No Results for “mercyy”, Did you mean “mercy”?")
        #expect(
            await find("xyzw").said(in: locale) == "No Results for “xyzw”, Check the spelling, or try another word."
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
        #expect(texts.adhkar.contains { $0.words.contains(nearest) })
        #expect(await find(nearest).isEmpty == false)
    }

    @Test func aKindThatFoundNothingIsLeftOut() async {
        var found = await find("mercy")
        found.programs = []
        found.collections = []

        #expect(found.kinds == [.notes, .adhkar])
        #expect(SearchFound().isEmpty)
    }

    @Test func theNearestWordIsOfferedOnlyWhereNothingWasFound() async {
        #expect(await find("mercy").nearest == nil)
        let found = await find("mercyy")
        #expect(found.isEmpty && found.nearest == "mercy")
    }

    private func find(_ typed: String) async -> SearchFound {
        let app = AppModels.bundledPreview(language: .english)
        let sources = await SearchSources(
            texts: app.search.prepare(), parts: app.corpus.parts, collections: [evening],
            programs: app.stores.library.programs,
            notes: [NoteText(id: UUID(), title: "", body: "Another"), mine]
        )
        return await sources.found(typed)
    }
}
