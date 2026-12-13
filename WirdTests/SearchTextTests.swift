import Foundation
import Testing
@testable import Wird

/// How words are keyed for search, whatever their spelling. No Arabic is typed here but by its code points.
struct SearchTextTests {
    @Test func aDhikrIsFoundWithOrWithoutTheSpacesBetweenItsWords() {
        #expect(SearchQuery("subhan allah").isIn(SearchText.wordsKey("Subḥānallāh")))
        #expect(SearchQuery("subhanallah").isIn(SearchText.wordsKey("Subḥān Allāh")))
        #expect(SearchQuery("audhu").isIn(SearchText.wordsKey("A‘ūdhu bi-llāh")))
        #expect(!SearchQuery("rain").isIn(SearchText.wordsKey("restrain")))
        #expect(!SearchQuery("?").isIn(SearchText.wordsKey("restrain")))
        let praise = "\u{0627}\u{0644}\u{062D}\u{0645}\u{062F} \u{0644}\u{0644}\u{0647}"
        #expect(SearchQuery(praise.replacing(" ", with: "")).isIn(SearchText.wordsKey(praise)))
        let blessing = "\u{0635}\u{0644}\u{0649} \u{0627}\u{0644}\u{0644}\u{0647}"
            + " \u{0639}\u{0644}\u{064A}\u{0647} \u{0648}\u{0633}\u{0644}\u{0645}"
        #expect(SearchQuery(blessing).isIn(SearchText.wordsKey("\u{FDFA}")))
        let adhkar = "\u{0623}\u{0630}\u{0643}\u{0627}\u{0631}"
        #expect(SearchQuery("\u{0627}\u{0630}\u{0643}\u{0627}\u{0631}").isIn(SearchText.wordsKey(adhkar)))
    }

    @Test func aPartIsNamedByTheArabicWordWithOrWithoutItsArticle() throws {
        let path = try #require(Bundle.main.path(forResource: "ar", ofType: "lproj"))
        let juz = try #require(Bundle(path: path)).localizedString(forKey: "Juzʾ %@", value: "", table: nil)
        let word = String(juz.prefix { $0.isLetter })
        #expect(QuranSearch.names(SearchText.key(word), "juz", juz))
        #expect(QuranSearch.names(SearchText.key(String(word.dropFirst(2))), "juz", juz))
        #expect(QuranSearch.names("juz", "juz", juz))
        #expect(!QuranSearch.names("uz", "juz", juz))
    }

    @Test func theNearestWordIsOneLetterOffAndTheMostUsed() {
        let keys = ["rain falls", "rain", "ruin", "\u{0645}\u{0637}\u{0631}", "baqarah"]
        #expect(SearchText.nearest("rian", in: keys) == "rain")
        #expect(SearchText.nearest("rin", in: keys) == "rain")
        #expect(SearchText.nearest("Baqrah", in: keys) == "baqarah")
        #expect(SearchText.nearest("\u{0645}\u{0637}\u{0631}\u{0631}", in: keys) == "\u{0645}\u{0637}\u{0631}")
        for typed in ["xyzw", "ra", "rian falls", "255"] {
            #expect(SearchText.nearest(typed, in: keys) == nil, "\(typed)")
        }
    }

    @Test func aTranslationIsFoundFromAWordsStartAndShownFromNearIt() {
        let key = SearchText.wordsKey("O Allah, we ask You to restrain them by their necks; (rain) clouds.")
        #expect(SearchQuery("rain").isIn(key))
        #expect(SearchQuery("Rai").isIn(key))
        #expect(!SearchQuery("strain").isIn(key))
        let long = "one two three four five six seven eight nine ten rain falls"
        #expect(SearchText.excerpt(of: long, for: "rain") == "eight nine ten rain falls")
        #expect(SearchText.excerpt(of: "a b rain", for: "rain") == "a b rain")
    }
}
