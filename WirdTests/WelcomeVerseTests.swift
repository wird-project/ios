import Foundation
import Testing
@testable import Wird
import WirdData
import WirdDomain

struct WelcomeVerseTests {
    /// Compared byte for byte with what stands after the āyah's pause mark, so a new text of the source is noticed.
    @Test(.needsQuran) func theWelcomeShowsTheWholeSecondSentenceOfArRad28AsTheQuranHasIt() throws {
        let reader = try CorpusReader(language: .english, translation: .english, bundle: .main)
        let ayah = try #require(try reader.searchedAyat().first { $0.place.id == 13028 })

        let half = try #require(ayah.arabic.range(of: "\u{06D7} ", options: .literal))
        let end = try #require(ayah.arabic.range(of: "\u{00A0}", options: .literal))
        #expect(Array(WelcomeVerse.arabic.utf8) == Array(ayah.arabic[half.upperBound ..< end.lowerBound].utf8))
        let translation = try #require(ayah.translation)
        let sentence = try #require(translation.range(of: ". "))
        #expect(WelcomeVerse.english + "\"" == translation[sentence.upperBound...])

        #expect(WelcomeVerse.reference(in: .init(identifier: "en")) == "Ar-Ra'd 13:28")
        let surah = try #require(try reader.mushafSurahs().first { $0.surah.id == 13 }).surah
        #expect(WelcomeVerse.reference(in: .init(identifier: "ar_SA")) == "\(surah.arabicName) ٢٨")
    }
}
