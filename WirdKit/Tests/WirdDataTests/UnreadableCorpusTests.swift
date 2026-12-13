import Foundation
import Testing
@testable import WirdData

/// A file or a row this build cannot read.
struct UnreadableCorpusTests {
    @Test(arguments: ["damaged", "another format", "not there"]) func aQuranFileThatWillNotOpenCountsAsNone(
        _ fault: String
    ) throws {
        let fixture = try Fixture.make()
        let whole = fixture.quranPath + ".whole"
        try FileManager.default.copyItem(atPath: fixture.quranPath, toPath: whole)
        switch fault {
        case "damaged": try Data(repeating: 7, count: 4096).write(to: URL(filePath: fixture.quranPath))
        case "another format": try fixture.run("PRAGMA user_version = \(CorpusReader.quranFormat + 1)")
        default: try FileManager.default.removeItem(atPath: fixture.quranPath)
        }

        let reader = try fixture.reader()
        #expect(!reader.hasQuran)
        #expect(try reader.programs().count == Fixture.make().reader().programs().count, "the adhkār did not open")
        #expect(throws: (any Error).self) { try reader.surahReferences() }

        let next = try fixture.reader(quranPaths: [fixture.quranPath, whole])
        #expect(next.hasQuran, "the next file was not tried")
        #expect(try !next.surahReferences().isEmpty)
    }

    @Test func aFileWithoutATranslationIsReadInEnglishInItsArabicAlone() throws {
        let fixture = try Fixture.make()
        for table in ["quran_surah_translation", "corpus_translation"] {
            try fixture.run("DROP TABLE \(table)")
        }

        let reader = try fixture.reader(language: .english)
        #expect(reader.hasQuran)
        let surah = try #require(try reader.surahReference(surahID: 2))
        #expect(surah.nameSimple.utf8.elementsEqual(surah.arabicName.utf8), "the sūrah has no name in English")
        #expect(try reader.mushafPlace(ayahID: 2255)?.ayah.surah == surah)
        #expect(try reader.quranTranslation(for: .quranAyah(ayahID: 2255)) == nil)
        #expect(try reader.searchedAyat().map(\.translation) == [nil, nil])
        #expect(try reader.mushafQuarters().allSatisfy { $0.translation == nil })
        #expect(try reader.corpusInfo().quranEdition == "AR_EDITION")
    }

    @Test func aPageWithALineOfAnUnknownKindIsNoPage() throws {
        let fixture = try Fixture.make()
        #expect(try fixture.reader().mushafPage(fixturePage) != nil)

        try fixture
            .run("UPDATE quran_page_line SET kind = 'later' WHERE line = (SELECT MAX(line) FROM quran_page_line)")

        #expect(throws: CorpusReader.ReaderError.self) { try fixture.reader().mushafPage(fixturePage) }
    }
}
