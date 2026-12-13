import Testing
import WirdDomain

@Suite(.needsQuran)
struct MushafIndexTests {
    @Test func everySurahSaysWhereItBegins() throws {
        let surahs = try RepoArtifacts.reader(language: .english).mushafSurahs()
        #expect(surahs.map(\.id) == Array(1 ... 114))
        #expect(surahs.allSatisfy { $0.start.ayah.ayahInSurah == 1 })
        #expect(surahs[17].start.page == 293)
        #expect(surahs[17].start.juz == 15)
    }

    @Test func theQuartersAreEightToAJuzAndFourToAHizb() throws {
        let reader = try RepoArtifacts.reader(language: .english)
        let quarters = try reader.mushafQuarters()
        #expect(quarters.map(\.id) == Array(1 ... 240))
        #expect(quarters.allSatisfy {
            $0.start.juz == ($0.id - 1) / 8 + 1 && !$0.arabic.isEmpty && $0.translation != nil
        })
        #expect(quarters[1].start.ayah.verseKey == "2:26")
        #expect(quarters[1].start.page == 5)
        #expect(quarters[1].hizb == 1)
        #expect(quarters[1].fraction == 0.25)
        #expect(try quarters.filter { $0.id % 8 == 1 }.map(\.start.id) == reader.juzReferences().map(\.first.id))
    }

    @Test func aPlaceIsFoundFromItsAyahAlone() throws {
        let reader = try RepoArtifacts.reader()
        let place = try #require(try reader.mushafPlace(ayahID: 2255))
        #expect(place.page == 42)
        #expect(place.juz == 3)
        #expect(try reader.mushafPlace(ayahID: 999) == nil)
        #expect(try reader.mushafPlace(onPage: 22)?.ayah.verseKey == "2:142")
        #expect(try (1 ... 604).allSatisfy { try reader.mushafPlace(onPage: $0)?.page == $0 })
    }
}
