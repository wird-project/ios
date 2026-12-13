import Foundation
import Testing
@testable import Wird
import WirdUI

@MainActor
struct FoldedJuzTests {
    @Test func eachListKeepsItsOwnFoldsForTheNextOpening() {
        let settings = UserDefaults.ownForPreview()
        let folded = FoldedJuz(settings: settings)
        folded.toggle(1, in: .surahs)
        folded.toggle(30, in: .juz)
        folded.toggle(2, in: .juz)
        folded.toggle(2, in: .juz)

        let next = FoldedJuz(settings: settings)
        #expect((1 ... 30).filter { next.holds($0, in: .surahs) } == [1])
        #expect((1 ... 30).filter { next.holds($0, in: .juz) } == [30])
    }

    /// A phone already holds these two numbers: a bit for each juzʾ.
    @Test func whatAnEarlierBuildKeptIsRead() {
        let settings = UserDefaults.ownForPreview()
        settings.set(1 << 3 | 1 << 29, forKey: "quran.surahs.folded")
        let folded = FoldedJuz(settings: settings)
        #expect((1 ... 30).filter { folded.holds($0, in: .surahs) } == [3, 29])
    }
}
