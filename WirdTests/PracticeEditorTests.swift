import Foundation
import Testing
@testable import Wird
import WirdDomain

struct PracticeEditorTests {
    @Test func theLinePastASurahsLastAyahIsSaidInEachLanguage() throws {
        let key = "%@ has %lld āyāt. Enter %lld or less."
        for (language, count, noun) in [
            ("en", 110, "āyāt"),
            ("ar", 11, "\u{0622}\u{064A}\u{0629}"),
            ("ar", 110, "\u{0622}\u{064A}\u{0627}\u{062A}"),
        ] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
            let format = try #require(Bundle(path: path)).localizedString(forKey: key, value: "", table: nil)
            let line = String(format: format, locale: Locale(identifier: language), "X", count, count)
            #expect(
                line.contains("X") && line.contains(" \(count) \(noun)") && line.components(separatedBy: "\(count)")
                    .count == 3,
                "\(line)"
            )
        }
    }
}
