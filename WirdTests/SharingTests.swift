import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// Shipped Programs and the texts of the corpus may be shared; the reader's own Programs and Notes may not.
@MainActor
struct SharingTests {
    private let app = AppModels.bundledPreview(language: .english)
    private let locale = Locale(identifier: "en")

    @Test func aShippedProgramIsSharedWithItsSourceAndTheReadersOwnIsNot() throws {
        let shipped = try #require(app.stores.library.shippedPrograms.first { $0.id == .shipped(2701) })
        let source = try #require(app.stores.library.collection(of: shipped))
        let shared = try #require(shipped.shared(from: source, in: locale))
        #expect(try shared.hasPrefix("Morning\n") && shared.contains(#require(source.author)))

        let own = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        let library = app.stores.library
        library.keep(library.draft(copying: shipped, named: "A copy"), in: locale)
        app.stores.library.addProgram(to: own, name: "My own", schedule: nil)
        #expect(app.stores.library.ownPrograms.count == 2)
        for program in app.stores.library.ownPrograms {
            #expect(program.shared(from: app.stores.library.collection(of: program), in: locale) == nil)
        }
    }

    @Test(.needsQuran) func aDhikrAndAnAyahAreSharedAndANoteIsOnlyCopied() throws {
        let dhikr = try #require(try app.corpus.reader().adhkar().first { $0.verse == nil })
        for selection in [Selection.dhikr(dhikrID: dhikr.id), .quranAyah(ayahID: 2255)] {
            let words = try PracticeWords(
                Practice(adding: selection),
                in: app.corpus,
                notes: app.stores.notes
            )
            #expect(words.shared(in: locale) == words.plain(in: locale))
        }

        let noteID = try #require(app.stores.notes.create(
            in: nil,
            title: "",
            body: "Mine",
            firstSetNamed: "Notes"
        ))
        let note = try PracticeWords(
            Practice(adding: .note(noteID: noteID)),
            in: app.corpus,
            notes: app.stores.notes
        )
        #expect(note.plain(in: locale) == "Mine")
        #expect(note.shared(in: locale) == nil)
    }
}
