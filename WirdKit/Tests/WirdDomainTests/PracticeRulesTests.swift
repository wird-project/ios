import Testing
import WirdDomain

struct PracticeRulesTests {
    @Test func aTypedCountIsKeptWithinTheNumbersAReaderCanChoose() {
        #expect(Goal.typed(33, over: Goal(count: 1, open: false)) == Goal(count: 33, open: false))
        #expect(Goal.typed(5000, over: Goal(count: 1, open: false)) == Goal(count: 1000, open: false))
        #expect(Goal.typed(7, over: Goal(count: 33, open: true)) == Goal(count: 7, open: true), "Go Past It stays on")
        #expect(Goal.typed(7, over: .counted) == Goal(count: 7, open: true), "an older count with no number goes past")
    }

    @Test func noNumberLeavesTheCountAsItWas() {
        #expect(Goal.typed(nil, over: Goal(count: 33, open: true)) == Goal(count: 33, open: true))
        #expect(Goal.typed(0, over: Goal(count: 33, open: false)) == Goal(count: 33, open: false))
    }

    @Test func someAyatOfASurahAreKeptAsTheSurahWhenWholeAndNeverPastItsLast() {
        let kahf = SurahReference(id: 18, arabicName: "", nameSimple: "Al-Kahf", ayahCount: 110)
        #expect(Selection.ayat(1 ... 110, of: kahf) == .quranSurah(surahID: 18))
        #expect(Selection.ayat(1 ... 10, of: kahf) == .quranAyahRange(fromAyahID: 18001, toAyahID: 18010))
        #expect(Selection.ayat(5 ... 5, of: kahf) == .quranAyah(ayahID: 18005))
        #expect(Selection.ayat(1 ... 111, of: kahf) == nil)
        #expect(Selection.ayat(0 ... 10, of: kahf) == nil)
        #expect(Selection.quranAyahRange(fromAyahID: 18001, toAyahID: 18010).ayat(of: kahf) == 1 ... 10)
        #expect(Selection.quranSurah(surahID: 18).ayat(of: kahf) == 1 ... 110)
        #expect(Selection.quranAyahRange(fromAyahID: 18001, toAyahID: 19002).surahID == nil)
    }
}
