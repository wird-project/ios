import Foundation
import Testing
@testable import Wird
import WirdUI

private let combiningMarkSample = "a\u{0301}z\u{0654}"

struct ArabicTextTests {
    @Test func arabicContentIsTaggedArabic() {
        let attributed = ArabicText.languageTagged(combiningMarkSample)
        #expect(attributed.languageIdentifier == "ar")
    }

    @Test func taggingLeavesTheBytesAlone() {
        let attributed = ArabicText.languageTagged(combiningMarkSample)
        #expect(Array(String(attributed.characters).utf8) == Array(combiningMarkSample.utf8))
    }
}
