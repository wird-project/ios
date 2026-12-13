import Testing
import WirdDomain

struct MushafPartsTests {
    /// Three sūrahs of three, four and two āyāt, the second over two quarters of the next juzʾ.
    private let parts = MushafParts(
        surahs: [(2, 4, 1), (1, 3, 1), (3, 2, 2)].map { id, ayat, juz in
            MushafSurah(start: place(surah: id, ayah: 1, of: ayat, juz: juz))
        },
        quarters: [
            MushafQuarter(id: 9, start: place(surah: 2, ayah: 3, of: 4, juz: 2), arabic: "", translation: nil),
            MushafQuarter(id: 1, start: place(surah: 1, ayah: 1, of: 3, juz: 1), arabic: "", translation: nil),
            MushafQuarter(id: 5, start: place(surah: 1, ayah: 3, of: 3, juz: 1), arabic: "", translation: nil),
        ]
    )

    @Test func theAyatRunFromTheFirstSurahToTheLast() {
        #expect(parts.ayat == [1001, 1002, 1003, 2001, 2002, 2003, 2004, 3001, 3002])
        #expect(parts.ayat(in: nil) == parts.ayat)
        #expect(parts.ayat(in: 1003 ... 2002) == [1003, 2001, 2002])
        #expect(parts.ayat(in: 9001 ... 9002).isEmpty)
        #expect(parts.ayah(before: 2001) == 1003)
        #expect(parts.ayah(before: 1001) == nil)
    }

    @Test func aPartIsFoundByItsNumber() {
        #expect(parts.start(ofJuz: 2)?.id == 2003)
        #expect(parts.start(ofJuz: 3) == nil)
        #expect(parts.start(ofHizb: 2)?.id == 1003)
        #expect(parts.surahs(inJuz: 1).map(\.id) == [1, 2])
        #expect(parts.quarters(inJuz: 1).map(\.id) == [1, 5])
    }

    @Test(arguments: [(1002, 1), (1003, 2), (2002, 2), (2003, 3), (3002, 3)])
    func anAyahStandsInTheHizbLastBegunBeforeIt(ayah: Int, hizb: Int) {
        #expect(parts.hizb(ofAyah: ayah) == hizb)
    }

    @Test func withNoQuranThereIsNothing() {
        let none = MushafParts()
        #expect(none.ayat.isEmpty && none.ayat(in: 1001 ... 1007).isEmpty)
        #expect(none.start(ofJuz: 1) == nil && none.hizb(ofAyah: 1001) == nil)
    }
}

private func place(surah: Int, ayah: Int, of count: Int, juz: Int) -> MushafPlace {
    let surah = SurahReference(id: surah, arabicName: "", nameSimple: "", ayahCount: count)
    return MushafPlace(
        ayah: AyahReference(
            id: surah.id * 1000 + ayah, surah: surah, ayahInSurah: ayah, verseKey: "\(surah.id):\(ayah)"
        ),
        page: 1, juz: juz
    )
}
