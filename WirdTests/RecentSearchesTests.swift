import Foundation
import Testing
@testable import Wird

struct RecentSearchesTests {
    @Test func theNewestStandsFirstAndOnce() {
        var recent = RecentSearches(rawValue: "rain\nmercy")
        recent.keep("sleep")
        recent.keep(" mercy ")
        #expect(recent.words == ["mercy", "sleep", "rain"])
        #expect(recent.rawValue == "mercy\nsleep\nrain", "what is stored on phones changed its shape")
    }

    @Test func tenAreKeptAndABlankOneIsNot() {
        var recent = RecentSearches()
        (1 ... 12).forEach { recent.keep("\($0)") }
        recent.keep(" \n ")
        #expect(recent.words == (3 ... 12).reversed().map(String.init))
    }

    @Test func aPastedLineBreakDoesNotMakeTwo() {
        var recent = RecentSearches()
        recent.keep("ask\nfor rain")
        #expect(recent.words == ["ask for rain"])
    }

    @Test func oneIsTakenOutOrAll() {
        var recent = RecentSearches(rawValue: "a\nb\nc")
        recent.remove(at: [1])
        #expect(recent.words == ["a", "c"])
        recent.clear()
        #expect(recent == RecentSearches())
    }
}
