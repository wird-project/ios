import Foundation
import Testing
import WirdData
import WirdDomain

@Suite(.needsQuran) struct PartOfAnAyahTests {
    @Test func everyHizbRunsFromWhereTheLastEnded() throws {
        let hizb = try RepoArtifacts.reader().hizbReferences()
        #expect(hizb.map(\.id) == Array(1 ... 60))
        #expect(hizb[0].first.verseKey == "1:1" && hizb[0].last.verseKey == "2:74")
        #expect(hizb[59].last.verseKey == "114:6")
        #expect(zip(hizb, hizb.dropFirst()).allSatisfy { $0.last.id < $1.first.id })
    }

    @Test func aShareOfTheQuranEndsOnTheMushafsOwnMarks() throws {
        let reader = try RepoArtifacts.reader()
        let whole = Selection.quranJuzRange(startJuzID: 1, count: 30)

        for juz in try reader.juzReferences() {
            let range = try reader.sharedRange(of: whole, by: Share(amount: 1, unit: .juz))
            #expect(range.end(from: juz.first.id) == juz.last.id, "juzʾ \(juz.id)")
        }
        let hizb = try reader.sharedRange(of: whole, by: Share(amount: 2, unit: .hizb))
        #expect(hizb.ayat.count == 6236 && hizb.ayat.last?.unit == 60)
        #expect(try hizb.end(from: 1001) == reader.juzReferences().first?.last.id)

        let pages = try reader.sharedRange(of: whole, by: Share(amount: 1, unit: .pages))
        #expect(pages.end(from: 1001) == 1007 && pages.ayat.last?.unit == 604)

        let ayat = try reader.sharedRange(of: .quranSurah(surahID: 2), by: Share(amount: 10, unit: .ayat))
        #expect(ayat.end(from: 2001) == 2010)
    }

    @Test func aHizbIsTwoToAJuz() throws {
        let reader = try RepoArtifacts.reader()
        let juz = try reader.quranSpan(for: .quranJuz(juzID: 30)).ayat.map(\.id)
        #expect(try reader.quranSpan(for: .quranHizbRange(startHizbID: 59, count: 2)).ayat.map(\.id) == juz)
        #expect(try reader.quranSpan(for: .quranHizb(hizbID: 60)).ayat.first?.id == 87001)
    }

    @Test func aDhikrCutFromTheQuranIsItsAyatsOwnBytesAndNamesThem() throws {
        let reader = try RepoArtifacts.reader()
        var verses: Set<Selection> = []
        for case let .dhikr(id) in try reader.programs().flatMap(\.practices).map(\.selection) {
            let dhikr = try #require(try reader.dhikr(id: id))
            guard let verse = dhikr.verse else { continue }
            verses.insert(verse)
            let source = try Array(reader.quranSpan(for: verse).displayText.utf8)
            #expect(source.firstRange(of: Array(dhikr.arabic.utf8)) != nil, "dhikr \(id) is not a stretch of its āyāt")
        }
        #expect(verses == [
            .quranAyah(ayahID: 2201), .quranAyah(ayahID: 3173), .quranAyah(ayahID: 9129), .quranAyah(ayahID: 21087),
            .quranAyahRange(fromAyahID: 43013, toAyahID: 43014),
        ])
    }
}
