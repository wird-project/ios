import Foundation
import Testing
import WirdData
import WirdDomain

private let baqarah = SurahReference(id: 2, arabicName: combiningMarkSample, nameSimple: "Al-Baqarah", ayahCount: 286)
private let imran = SurahReference(id: 3, arabicName: "AR_3", nameSimple: "Ali 'Imran", ayahCount: 200)
private let sajdah = SurahReference(id: 32, arabicName: "AR_32", nameSimple: "As-Sajdah", ayahCount: 30)
private let ikhlas = SurahReference(id: 112, arabicName: "AR_112", nameSimple: "Al-Ikhlas", ayahCount: 4)
private let nas = SurahReference(id: 114, arabicName: "AR_114", nameSimple: "An-Nas", ayahCount: 6)

private let stub = StubReader(
    surahs: [2: baqarah, 3: imran, 32: sajdah, 112: ikhlas, 114: nas],
    ayahs: [
        2255: AyahReference(id: 2255, surah: baqarah, ayahInSurah: 255, verseKey: "2:255"),
        3190: AyahReference(id: 3190, surah: imran, ayahInSurah: 190, verseKey: "3:190"),
        3200: AyahReference(id: 3200, surah: imran, ayahInSurah: 200, verseKey: "3:200"),
        3002: AyahReference(id: 3002, surah: imran, ayahInSurah: 2, verseKey: "3:2"),
    ]
)

private func label(_ selection: Selection) throws -> SpanLabel? {
    try SpanLabel.resolve(selection, using: stub)
}

struct SpanLabelTests {
    @Test func ayahIsNamedByItsSurahAndVerseKey() throws {
        let single = try #require(try label(.quranAyah(ayahID: 2255)))
        #expect(single.latinName == SpanName(start: "Al-Baqarah"))
        #expect(single.reference == .ayah(verseKey: "2:255"))

        let arabicName = try #require(single.arabicName)
        #expect(Array(arabicName.start.utf8) == Array(combiningMarkSample.utf8))
        #expect(arabicName.end == nil)
    }

    @Test func ayahRangeInOneSurahCollapsesToTheStandardCitation() throws {
        let within = try #require(try label(.quranAyahRange(fromAyahID: 3190, toAyahID: 3200)))
        #expect(within.latinName == SpanName(start: "Ali 'Imran"))
        #expect(within.reference == .ayahRange(from: "3:190", through: "200", withinSurah: true))
    }

    @Test func ayahRangeAcrossSurahsCarriesBothEndsWhole() throws {
        let across = try #require(try label(.quranAyahRange(fromAyahID: 2255, toAyahID: 3002)))
        #expect(across.latinName == SpanName(start: "Al-Baqarah", end: "Ali 'Imran"))
        #expect(across.reference == .ayahRange(from: "2:255", through: "3:2", withinSurah: false))
    }

    @Test func surahIsCitedByNumberAndLength() throws {
        let surah = try #require(try label(.quranSurah(surahID: 32)))
        #expect(surah.latinName == SpanName(start: "As-Sajdah"))
        #expect(surah.reference == .surah(id: 32, ayahCount: 30))
    }

    @Test func surahRangeNamesItsEnds() throws {
        let range = try #require(try label(.quranSurahRange(startSurahID: 112, count: 3)))
        #expect(range.latinName == SpanName(start: "Al-Ikhlas", end: "An-Nas"))
        #expect(range.reference == .surahRange(from: 112, through: 114))

        let degenerate = try #require(try label(.quranSurahRange(startSurahID: 112, count: 1)))
        #expect(degenerate.reference == .surah(id: 112, ayahCount: 4))
        #expect(degenerate.latinName?.end == nil)
    }

    @Test func juzIsNamedByNumberAlone() throws {
        let single = try #require(try label(.quranJuz(juzID: 30)))
        #expect(single.arabicName == nil)
        #expect(single.latinName == nil)
        #expect(single.reference == .juz(from: 30, through: 30))

        let range = try #require(try label(.quranJuzRange(startJuzID: 28, count: 3)))
        #expect(range.reference == .juz(from: 28, through: 30))
        #expect(try label(.quranJuzRange(startJuzID: 30, count: 1))?.reference == .juz(from: 30, through: 30))
    }

    @Test func hizbIsNamedByNumberAlone() throws {
        #expect(try label(.quranHizb(hizbID: 60))?.reference == .hizb(from: 60, through: 60))
        #expect(try label(.quranHizbRange(startHizbID: 59, count: 2))?.reference == .hizb(from: 59, through: 60))
    }

    @Test(.needsQuran) func everyShippedPracticeOpensToRealContent() throws {
        let reader = try RepoArtifacts.reader()
        var checked = 0

        for practice in try reader.programs().flatMap(\.practices) {
            checked += 1
            switch practice.selection {
            case let .dhikr(dhikrID):
                let text = try #require(
                    try reader.dhikr(id: dhikrID),
                    "dhikr \(dhikrID) is prescribed by a shipped Practice but absent from the corpus"
                )
                #expect(!text.arabic.isEmpty)
            default:
                let label = try #require(
                    try SpanLabel.resolve(practice.selection, using: reader),
                    "Qurʾān Practice \(practice.id.identifierToken) resolves to no span identity"
                )
                switch label.reference {
                case let .ayah(verseKey):
                    #expect(!verseKey.isEmpty)
                case let .ayahRange(from, through, _):
                    #expect(!from.isEmpty)
                    #expect(!through.isEmpty)
                case let .surah(id, ayahCount):
                    #expect(id > 0)
                    #expect(ayahCount > 0)
                case let .surahRange(from, through):
                    #expect(from > 0)
                    #expect(through > from)
                case let .juz(from, through), let .hizb(from, through):
                    #expect(from > 0)
                    #expect(through >= from)
                }
            }
        }
        #expect(checked > 0, "no Practice was reached — a loop that checks nothing passes")
    }

    @Test func unresolvableSpansAreNotInvented() throws {
        #expect(try label(.quranAyah(ayahID: 999_999)) == nil)
        #expect(try label(.quranSurah(surahID: 999)) == nil)
        #expect(try label(.quranSurahRange(startSurahID: 112, count: 99)) == nil)
        #expect(try label(.dhikr(dhikrID: 15)) == nil)
    }
}
