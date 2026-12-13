import Foundation
import GRDB
import Testing
@testable import WirdData
import WirdDomain

/// What is read of the Qurʾān: its parts, its text and its pages, each byte as it stands in the file.
struct QuranReaderTests {
    @Test func surahBrowseListsTheMushafsOwnOrder() throws {
        let surahs = try Fixture.make().reader().surahReferences()
        #expect(surahs.map(\.id) == [2])
        #expect(surahs[0].ayahCount == 286)
        #expect(Array(surahs[0].arabicName.utf8) == Array(combiningMarkSample.utf8))
    }

    @Test func ayahBrowseCarriesItsSurahAndKeepsMushafOrder() throws {
        let ayat = try Fixture.make().reader().ayahReferences(inSurah: 2)
        #expect(ayat.map(\.id) == [2255, 2256])
        #expect(ayat.map(\.verseKey) == ["2:255", "2:256"])
        #expect(ayat.allSatisfy { $0.surah.id == 2 })
    }

    @Test func ayahBrowseOfAnAbsentSurahIsEmpty() throws {
        #expect(try Fixture.make().reader().ayahReferences(inSurah: 999).isEmpty)
    }

    @Test func juzBrowseStatesTheAyatEachRunsBetween() throws {
        let juz = try Fixture.make().reader().juzReferences()
        #expect(juz.map(\.id) == [3])
        #expect(juz[0].first.verseKey == "2:255")
        #expect(juz[0].last.verseKey == "2:256")
    }

    @Test func quranReferencesAreIdentityOnly() throws {
        let reader = try Fixture.make().reader()

        let labelled = try #require(try reader.ayahReference(ayahID: 2256))
        let identityStrings = [labelled.verseKey, labelled.surah.arabicName, labelled.surah.nameSimple]
        #expect(!identityStrings.contains { $0.contains("U_256") || $0.contains("Q_256") })

        let ayah = try #require(try reader.ayahReference(ayahID: 2255))
        #expect(ayah.id == 2255)
        #expect(ayah.ayahInSurah == 255)
        #expect(ayah.verseKey == "2:255")
        #expect(ayah.surah.id == 2)
        #expect(ayah.surah.nameSimple == "Al-Baqarah")
        #expect(ayah.surah.ayahCount == 286)
        #expect(Array(ayah.surah.arabicName.utf8) == Array(combiningMarkSample.utf8))

        let surah = try #require(try reader.surahReference(surahID: 2))
        #expect(surah == ayah.surah)

        #expect(try reader.ayahReference(ayahID: 999_999) == nil)
        #expect(try reader.surahReference(surahID: 999) == nil)
    }

    @Test func ayahTextIsByteFaithfulInBothEncodings() throws {
        let span = try Fixture.make().reader().quranSpan(for: .quranAyah(ayahID: 2255))
        let ayah = try #require(span.ayat.first)
        #expect(Array(ayah.displayText.utf8) == Array(combiningMarkSample.utf8))
        #expect(Array(ayah.canonicalText.utf8) == Array(combiningMarkSample.utf8))
    }

    @Test func joiningInsertsTheDeclaredSeparatorAndNothingElse() throws {
        let span = try Fixture.make().reader().quranSpan(for: .quranSurah(surahID: 2))
        #expect(span.ayat.count == 2)

        let display = Array(span.displayText.utf8)
        let displayParts = span.ayat.map { Array($0.displayText.utf8) }
        let displaySeparator = Array(QuranSpanText.displaySeparator.utf8)
        #expect(display.count == displayParts.reduce(0) { $0 + $1.count }
            + displaySeparator.count * (span.ayat.count - 1))
        #expect(display == displayParts[0] + displaySeparator + displayParts[1])

        let canonical = Array(span.canonicalText.utf8)
        let canonicalParts = span.ayat.map { Array($0.canonicalText.utf8) }
        let canonicalSeparator = Array(QuranSpanText.copySeparator.utf8)
        #expect(canonical == canonicalParts[0] + canonicalSeparator + canonicalParts[1])
    }

    @Test func theSeparatorsAreTheDeclaredCodePoints() {
        #expect(Array(QuranSpanText.displaySeparator.unicodeScalars.map(\.value)) == [0x20])
        #expect(Array(QuranSpanText.copySeparator.unicodeScalars.map(\.value)) == [0x0A, 0x0A])
    }

    @Test func aSingleAyahSpanIsItsOwnBytes() throws {
        let span = try Fixture.make().reader().quranSpan(for: .quranAyah(ayahID: 2256))
        #expect(Array(span.displayText.utf8) == Array("Q_256".utf8))
        #expect(Array(span.canonicalText.utf8) == Array("U_256".utf8))
    }

    @Test func aNoteSelectionThrowsRatherThanReturningNothing() throws {
        let reader = try Fixture.make().reader()
        #expect(throws: CorpusReader.ReaderError.self) {
            try reader.quranSpan(for: .note(noteID: UUID()))
        }
    }

    @Test func aSpanWithNoRowsIsEmptyRatherThanAnError() throws {
        let span = try Fixture.make().reader().quranSpan(for: .quranSurah(surahID: 99))
        #expect(span.isEmpty)
        #expect(span.displayText.isEmpty)
    }

    @Test func aPageComesBackInPrintedOrder() throws {
        let page = try #require(try Fixture.make().reader().mushafPage(fixturePage))

        #expect(page.number == fixturePage)
        #expect(page.lines.map(\.number) == [1, 2, 3, 4])
        #expect(page.lines.map(\.kind) == [.surahName, .basmala, .ayah, .ayah])
        #expect(page.lines[2].words.map(\.text) == [combiningMarkSample, "w2", "w3"])
    }

    @Test func aHeaderLineCarriesItsSurahAndNoWords() throws {
        let page = try #require(try Fixture.make().reader().mushafPage(fixturePage))

        #expect(page.lines[0].surah == 2)
        #expect(page.lines[0].words.isEmpty)
        #expect(page.lines[1].surah == nil)
        #expect(page.lines[1].words.isEmpty)
        #expect(page.lines[2].surah == nil)
    }

    @Test func wordTextIsByteFaithfulAndGlyphCodesLoseOnlyTheSpaceNoFontCarries() throws {
        let page = try #require(try Fixture.make().reader().mushafPage(fixturePage))
        let words = page.lines[2].words

        #expect(Array(words[0].text.utf8) == Array(combiningMarkSample.utf8))
        #expect(Array(words[0].glyph.utf8) == Array("\u{FC41}".utf8))
        #expect(Array(words[2].glyph.utf8) == Array("\u{FC43}\u{FC44}".utf8))
        #expect(words[2].pieces == ["\u{FC43}", "\u{FC44}"])
        #expect(words[0].pieces == ["\u{FC41}"])
        #expect(words.allSatisfy { $0.ayahID == 2255 })
    }

    @Test func aPageCarriesItsAyatWholeForCopy() throws {
        let page = try #require(try Fixture.make().reader().mushafPage(fixturePage))

        #expect(page.ayat.map(\.verseKey) == ["2:255", "2:256"])
        #expect(Array(page.span.canonicalText.utf8)
            == Array((combiningMarkSample + QuranSpanText.copySeparator + "U_256").utf8))
    }

    @Test func aPageOutsideTheMushafIsNilRatherThanAnError() throws {
        let reader = try Fixture.make().reader()
        #expect(try reader.mushafPage(0) == nil)
        #expect(try reader.mushafPage(605) == nil)
        #expect(try reader.mushafPage(43)?.lines.isEmpty == true)
    }

    @Test func everySpanShapeOpensOnThePageItsFirstAyahIsPrintedOn() throws {
        let reader = try Fixture.make().reader()

        #expect(try reader.openingPage(for: .quranAyah(ayahID: 2256)) == fixturePage)
        #expect(try reader.openingPage(for: .quranAyahRange(fromAyahID: 2255, toAyahID: 2256)) == fixturePage)
        #expect(try reader.openingPage(for: .quranSurah(surahID: 2)) == fixturePage)
        #expect(try reader.openingPage(for: .quranSurahRange(startSurahID: 2, count: 2)) == fixturePage)
        #expect(try reader.openingPage(for: .quranJuz(juzID: 3)) == fixturePage)
        #expect(try reader.openingPage(for: .quranJuzRange(startJuzID: 3, count: 2)) == fixturePage)
    }

    @Test func anUnresolvableSpanOpensNowhereAndADhikrThrows() throws {
        let reader = try Fixture.make().reader()

        #expect(try reader.openingPage(for: .quranSurah(surahID: 99)) == nil)
        #expect(throws: CorpusReader.ReaderError.self) {
            try reader.openingPage(for: .dhikr(dhikrID: 15))
        }
    }
}
