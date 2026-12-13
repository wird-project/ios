import Foundation
import WirdDomain

/// The Qurʾān found by its names, its numbers and its words, in the Arabic and in the translation.
nonisolated struct QuranSearch: Sendable {
    /// A number: each kind that has one so numbered, or none.
    struct Numbered {
        var surah: MushafSurah?
        var juz: Int?
        var hizb: Int?
        var page: Int?

        var isEmpty: Bool { surah == nil && juz == nil && hizb == nil && page == nil }
    }

    /// An āyah asked by its sūrah and its number in it.
    struct Asked: Sendable {
        let surah: MushafSurah
        let ayah: Int
        /// Where it stands, or the last āyah of a sūrah that has fewer.
        let place: MushafPlace

        var isMissing: Bool { place.ayah.ayahInSurah != ayah }
    }

    /// An āyah that holds the words, in the language they were typed in.
    struct Hit: Identifiable, Sendable {
        let ayah: SearchedAyah
        let isArabic: Bool

        var id: Int { ayah.place.id }
        var text: String { isArabic ? ayah.arabic : ayah.translation ?? "" }
    }

    struct Found {
        var numbered: Numbered?
        var surahs: [MushafSurah] = []
        /// `nil` where the text is not searched: a number, or a single letter.
        var hits: [Hit]?
    }

    /// Each āyah's Arabic and translation as they are searched, in the āyāt's order. Making them takes a moment, so
    /// they are kept on the phone for each version of the corpus.
    struct Keys: Sendable {
        var arabic: [String]
        /// Each with a space before it, so that a word is found from its start.
        var english: [String]

        init(of ayat: [SearchedAyah]) {
            arabic = ayat.map { SearchText.key($0.arabic) }
            english = ayat.map { " " + SearchText.wordsKey($0.translation ?? "") }
        }

        /// Kept as lines, the Arabic's and then the translation's: no key holds a line break.
        init?(contentsOf file: URL, count: Int) {
            guard let kept = try? String(contentsOf: file, encoding: .utf8) else { return nil }
            let lines = kept.split(separator: "\n", omittingEmptySubsequences: false)
            guard lines.count == count * 2 else { return nil }
            arabic = lines[..<count].map(String.init)
            english = lines[count...].map(String.init)
        }

        func write(to file: URL) throws {
            try Data((arabic + english).joined(separator: "\n").utf8).write(to: file, options: .atomic)
        }
    }

    let ayat: [SearchedAyah]
    let surahs: [MushafSurah]
    let keys: Keys
    private let arabicKeys: [[Unicode.Scalar]]
    /// Each sūrah's names as they are searched, with and without the article.
    private let names: [[[Unicode.Scalar]]]

    init(ayat: [SearchedAyah], surahs: [MushafSurah], keys: Keys? = nil) {
        self.ayat = ayat
        self.surahs = surahs
        self.keys = keys ?? Keys(of: ayat)
        arabicKeys = self.keys.arabic.map { Array($0.unicodeScalars) }
        names = surahs.map { surah in
            [surah.surah.nameSimple, surah.surah.arabicName].map { Self.spaced(SearchText.key($0)) }
                .flatMap { [$0, Self.withoutArticle($0)] }.map { Array(Self.sounded($0).unicodeScalars) }
        }
    }

    func find(_ typed: String) -> Found {
        let query = SearchText.key(typed.trimmingCharacters(in: .whitespaces))
        guard !query.isEmpty else { return Found() }
        guard !SearchText.wordsKey(query).isEmpty else { return Found(hits: []) }
        if let numbered = numbered(query) {
            return Found(numbered: numbered)
        }
        let name = Array(Self.sounded(Self.named(query)).unicodeScalars)
        let named = zip(surahs, names)
            .filter { $0.1.contains { SearchText.holds($0, name, joins: true, fromWordStart: true) } }.map(\.0)
        guard query.count > 1 else { return Found(surahs: named) }
        let isArabic = SearchText.isArabic(query)
        let hits: [Int]
        if isArabic {
            let letters = Array(query.unicodeScalars)
            hits = ayat.indices.filter { SearchText.holds(arabicKeys[$0], letters) }
        } else {
            let words = " " + SearchText.wordsKey(query)
            let isMarked = typed.contains { SearchText.apostrophes.contains($0) }
            hits = ayat.indices.filter { index in
                Self.contains(keys.english[index], words)
                    && (isMarked || Self.holdsWhole(ayat[index].translation ?? "", words))
            }
        }
        return Found(surahs: named, hits: hits.map { Hit(ayah: ayat[$0], isArabic: isArabic) })
    }

    /// «2:255», «Al-Baqarah 255» or «البقرة ٢٥٥»: a sūrah and the number of an āyah in it, which it may not have.
    func asked(_ typed: String) -> Asked? {
        guard let (surah, ayah) = surahAndNumber(typed) else { return nil }
        let places = ayat.lazy.map(\.place).filter { $0.ayah.surah.id == surah.id }
        return (places.first { $0.ayah.ayahInSurah == ayah } ?? places.last)
            .map { Asked(surah: surah, ayah: ayah, place: $0) }
    }

    private func surahAndNumber(_ typed: String) -> (MushafSurah, Int)? {
        let query = SearchText.key(typed.trimmingCharacters(in: .whitespaces))
        if let verse = query.wholeMatch(of: /(\d+) ?: ?(\d+)/), let surah = Int(verse.1), let ayah = Int(verse.2) {
            return surahs.first { $0.id == surah }.map { ($0, ayah) }
        }
        guard let space = query.lastIndex(of: " "), let ayah = Int(query[query.index(after: space)...]) else {
            return nil
        }
        let name = Self.spaced(String(query[..<space]))
        let names = { (surah: MushafSurah) in
            [surah.surah.nameSimple, surah.surah.arabicName].map { SearchText.key($0) }
                .flatMap { [Self.spaced($0), Self.spaced(Self.withoutArticle($0))] }
        }
        let exact = surahs.first { names($0).contains(name) }
        let begun = surahs.filter { names($0).contains { $0.hasPrefix(name) } }
        return (exact ?? (begun.count == 1 ? begun[0] : nil)).map { ($0, ayah) }
    }

    /// «al-baqarah» as «al baqarah».
    private static func spaced(_ name: String) -> String {
        name.replacing("-", with: " ")
    }

    /// A sūrah's name as typed: «surat al-fatihah» and «سورة الفاتحة» as «fatihah» and «فاتحه».
    private static func named(_ query: String) -> String {
        var words = spaced(query).split(separator: " ")
        if words.count > 1, surahWords.contains(String(words[0])) {
            words.removeFirst()
        }
        return withoutArticle(words.joined(separator: " "))
    }

    /// «Yaseen», «Faatiha» and «Muminoon» as the names are spelled: a long vowel and a doubled letter as one.
    private static func sounded(_ name: String) -> String {
        let short = [("aa", "a"), ("ee", "i"), ("oo", "u"), ("ou", "u"), ("e", "i")].reduce(name) {
            $0.replacing($1.0, with: $1.1)
        }
        return String(short.reduce(into: [Character]()) {
            if $1 != $0.last || !$1.isASCII {
                $0.append($1)
            }
        })
    }

    /// A word of the translation with a ʿ is found without it only once it is typed whole: «shuayb» finds «Shuʿayb»,
    /// and «rain» does not find «Rāʿinā».
    private static func holdsWhole(_ translation: String, _ words: String) -> Bool {
        guard contains(translation, "\u{02BF}"), let last = words.split(separator: " ").last else { return true }
        let rest = translation.split { !($0.isLetter || $0.isNumber || SearchText.apostrophes.contains($0)) }
            .map { word in
                let key = SearchText.key(String(word))
                return word.contains("\u{02BF}" as Character) && key.hasPrefix(last) && key != last ? "" : key
            }
        return contains(" " + rest.filter { !$0.isEmpty }.joined(separator: " "), words)
    }

    /// A byte search: `String.contains` compares characters, which is several times slower over the whole translation.
    private static func contains(_ text: String, _ part: String) -> Bool {
        var (text, part) = (text, part)
        return text.withUTF8 { text in
            part.withUTF8 { part in memmem(text.baseAddress, text.count, part.baseAddress, part.count) != nil }
        }
    }

    /// Where a page begins.
    func start(ofPage page: Int) -> MushafPlace? {
        ayat.first { $0.place.page == page }?.place
    }

    /// «20» of every kind, and «juz 20», «ḥizb 20», «page 20» or «surah 20» of the one.
    private func numbered(_ query: String) -> Numbered? {
        let words = query.split(separator: " ").map(String.init)
        guard let last = words.last, let number = Int(last) else { return nil }
        let surah = surahs.first { $0.id == number }
        let juz = Mushaf.juz.contains(number) ? number : nil
        let hizb = (1 ... 60).contains(number) ? number : nil
        let page = Mushaf.pages.contains(number) ? number : nil
        if words.count == 1 {
            return Numbered(surah: surah, juz: juz, hizb: hizb, page: page)
        }
        guard words.count == 2 else { return nil }
        return switch words[0] {
        case let kind where Self.surahWords.contains(kind): Numbered(surah: surah)
        case let kind where Self.names(kind, "juz", String(localized: "Juzʾ \(String())")): Numbered(juz: juz)
        case let kind where Self.names(kind, "hizb", String(localized: "Ḥizb \(String())")): Numbered(hizb: hizb)
        case let kind where Self.names(kind, "page", String(localized: "Page \(String())")): Numbered(page: page)
        default: nil
        }
    }

    private static let surahWords = ["surah", "surat", "sura", "\u{0633}\u{0648}\u{0631}\u{0647}"]

    /// Whether what was typed is «juz», or the word the app names one by, with or without its article.
    static func names(_ typed: String, _ latin: String, _ named: String) -> Bool {
        let name = SearchText.key(named).filter(\.isLetter)
        return [latin, name, withoutArticle(name)].contains(typed)
    }

    /// «Al-Kahf» starts with «k», as «الكهف» does with «ك», and «ash shams» with «s».
    private static func withoutArticle(_ name: String) -> String {
        if let article = name.prefixMatch(of: /a(l|li|n|r|s|sh|t|th|d|dh|z)[ -]/) {
            return String(name[article.range.upperBound...])
        }
        return name.hasPrefix("\u{0627}\u{0644}") ? String(name.dropFirst(2)) : name
    }
}

nonisolated extension [QuranSearch.Hit] {
    /// The āyāt of one sūrah after the other.
    var bySurah: [[QuranSearch.Hit]] {
        reduce(into: []) { groups, hit in
            if groups.last?.last?.ayah.place.ayah.surah.id == hit.ayah.place.ayah.surah.id {
                groups[groups.count - 1].append(hit)
            } else {
                groups.append([hit])
            }
        }
    }
}
