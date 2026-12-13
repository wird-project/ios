import Foundation
import WirdDomain

/// A dhikr with the words it is found by, in both scripts and the transliteration.
nonisolated struct KeyedDhikr: Identifiable, Sendable {
    let dhikr: DhikrText
    let key: String

    var id: Int { dhikr.id }

    init(_ dhikr: DhikrText) {
        self.dhikr = dhikr
        key = SearchText.wordsKey(Self.words(of: dhikr))
    }

    /// Everything it is found by, as it is written.
    var words: String { Self.words(of: dhikr) }

    private static func words(of dhikr: DhikrText) -> String {
        [dhikr.arabic, dhikr.translation, dhikr.transliteration].compactMap(\.self).joined(separator: " ")
    }

    /// By its words, or by the book and number of a hadith it comes from.
    func isFound(by query: SearchQuery) -> Bool {
        query.isIn(key) || dhikr.hadithReferences.contains { Self.cites($0, query.typed) }
    }

    /// Whether a hadith's reference is «Bukhari 1014» or «البخاري ١٠١٤»: every word of its book, and the number of the
    /// hadith in it. A volume and page («4/ 125», «p. 35», «ص٣٥») are no hadith's number.
    static func cites(_ reference: String, _ typed: String) -> Bool {
        let words = SearchText.key(typed).split(separator: " ").map(String.init)
        guard words.count > 1, let number = Int(words[words.count - 1]) else { return false }
        let named = reference.prefix { $0 != "(" }
        let numbers = named.split { $0 == "," || $0 == "،" }.compactMap { part -> Int? in
            let part = SearchText.key(String(part))
            guard !part.contains("/"), !part.hasPrefix("p."), part.prefixMatch(of: /ص\d/) == nil else { return nil }
            return part.firstMatch(of: /\d+/).flatMap { Int($0.output) }
        }
        let book = SearchText.wordsKey(String(named))
        return numbers.contains(number) && words.dropLast().allSatisfy { SearchQuery($0).isIn(book) }
    }
}
