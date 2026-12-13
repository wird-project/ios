import Testing
import WirdDomain

struct SelectionRoutingTests {
    /// Which reader a Selection opens is decided by `corpus` alone — dhikr on one side, every Qurʾān shape on the
    /// other.
    @Test func theDhikrKindOpensTheDhikrReaderAndEveryQuranShapeTheQuranSide() {
        let everyKind: [Selection] = [
            .dhikr(dhikrID: 1),
            .quranAyah(ayahID: 262),
            .quranAyahRange(fromAyahID: 1, toAyahID: 7),
            .quranSurah(surahID: 112),
            .quranSurahRange(startSurahID: 113, count: 2),
            .quranJuz(juzID: 30),
            .quranJuzRange(startJuzID: 29, count: 2),
            .quranHizb(hizbID: 60),
            .quranHizbRange(startHizbID: 59, count: 2),
        ]

        #expect(everyKind.filter { $0.corpus == .dhikr } == [.dhikr(dhikrID: 1)])

        for selection in everyKind.dropFirst() {
            #expect(
                selection.corpus == .quran,
                "\(selection) was not classified as Qurʾān — it would open in the dhikr reader"
            )
        }
    }
}
