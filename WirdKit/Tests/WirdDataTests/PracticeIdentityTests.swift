import Foundation
import Testing
import WirdData
import WirdDomain

private let longSample = String(repeating: combiningMarkSample + " ", count: 60)

struct PracticeIdentityTests {
    @Test func dhikrIdentityCarriesTheCorpusBytesWhole() throws {
        let stub = StubReader(adhkarRows: [7: DhikrText(id: 7, arabic: longSample, translation: combiningMarkSample)])

        let identity = try PracticeIdentity.resolve(.dhikr(dhikrID: 7), using: stub, notes: nil)
        guard case let .dhikr(text) = identity else {
            Issue.record("a dhikr Selection resolved to \(identity)")
            return
        }

        #expect(Array(text.arabic.utf8) == Array(longSample.utf8))
        #expect(try Array(#require(text.translation).utf8) == Array(combiningMarkSample.utf8))
    }

    @Test func quranIdentityIsTheSpanLabel() throws {
        let stub = StubReader(
            surahs: [112: SurahReference(
                id: 112, arabicName: combiningMarkSample, nameSimple: "Al-Ikhlas", ayahCount: 4
            )]
        )

        let identity = try PracticeIdentity.resolve(.quranSurah(surahID: 112), using: stub, notes: nil)
        guard case let .span(label) = identity else {
            Issue.record("a Qurʾān Selection resolved to \(identity)")
            return
        }

        #expect(label.latinName == SpanName(start: "Al-Ikhlas"))
        #expect(try Array(#require(label.arabicName).start.utf8) == Array(combiningMarkSample.utf8))
    }

    @Test func aNoteResolvesOnlyWhereTheReadersOwnStoreIsOpen() throws {
        let id = UUID()
        let stub = StubReader()
        let notes = StubNotes(row: NoteText(id: id, title: combiningMarkSample, body: longSample))

        let identity = try PracticeIdentity.resolve(.note(noteID: id), using: stub, notes: notes)
        guard case let .note(text) = identity else {
            Issue.record("a Note Selection resolved to \(identity) with the reader's store open")
            return
        }
        #expect(Array(text.title.utf8) == Array(combiningMarkSample.utf8))
        #expect(Array(text.body.utf8) == Array(longSample.utf8))

        #expect(
            try PracticeIdentity.resolve(.note(noteID: id), using: stub, notes: nil) == .unresolved,
            """
            a Note resolved to content with no notes source. The notification extension passes none — \
            it cannot open the user store at all — so anything but .unresolved there is content \
            arriving from nowhere
            """
        )
    }

    @Test func missingRowsResolveToUnresolved() throws {
        let empty = StubReader()

        #expect(try PracticeIdentity.resolve(.dhikr(dhikrID: 999_999), using: empty, notes: nil) == .unresolved)
        #expect(try PracticeIdentity.resolve(.quranAyah(ayahID: 999_999), using: empty, notes: nil) == .unresolved)
        #expect(try PracticeIdentity.resolve(.quranSurah(surahID: 999), using: empty, notes: nil) == .unresolved)
        #expect(try PracticeIdentity.resolve(.note(noteID: UUID()), using: empty, notes: StubNotes()) == .unresolved)
    }
}

private struct StubNotes: NotesReading {
    var row: NoteText?

    func note(id: UUID) throws -> NoteText? {
        row?.id == id ? row : nil
    }
}
