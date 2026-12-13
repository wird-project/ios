import Foundation

/// Texts and what is typed as they are compared: by their letters alone.
nonisolated enum SearchText {
    /// The key of the words alone: «[it is]» and «"And» are found by «it is» and «and».
    static func wordsKey(_ text: String) -> String {
        key(String(text.map { isOfWord($0) ? $0 : " " }))
    }

    private static func isOfWord(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || apostrophes.contains(character)
    }

    /// «Qur’ān», «Shu'ayb» and «A`ūdhu»: left out of a key, and no space between two words.
    static let apostrophes: Set<Character> = [
        "'",
        "`",
        "\u{02BB}",
        "\u{02BC}",
        "\u{02BE}",
        "\u{02BF}",
        "\u{2018}",
        "\u{2019}",
    ]

    /// The words as one types them: no marks over the letters, one alef, one hamza seat, «ة» as «ه», the Persian and
    /// Urdu letters as the Arabic, ligatures spelled out, no apostrophe or ʿ, one case, one space, Western digits. The
    /// print leaves out an alef that is read, and writes it small: «ٱلْكِتَـٰبُ», «ٱلصَّلَوٰةَ». Its key holds
    /// `omittedAlef` there, which an alef typed or none matches. Over «ى» the small alef is how it is read anyway.
    static func key(_ text: String) -> String {
        var key = ""
        var previous: Unicode.Scalar?
        for scalar in text.precomposedStringWithCompatibilityMapping.unicodeScalars {
            if scalar != "\u{0670}" {
                if !isLeftOut(scalar) {
                    key.unicodeScalars.append(asTyped[scalar] ?? scalar)
                }
            } else if previous != "\u{0649}" {
                if previous == "\u{0648}" {
                    key.unicodeScalars.removeLast()
                }
                key.unicodeScalars.append(omittedAlef)
            }
            previous = scalar
        }
        return key.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .split(separator: " ").joined(separator: " ")
    }

    private static func isLeftOut(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0610 ... 0x061A, 0x064B ... 0x065F, 0x06D6 ... 0x06DC, 0x06DF ... 0x06E8, 0x06EA ... 0x06ED: true
        case 0x0640, 0x0621, 0x0626: true
        default: apostrophes.contains(Character(scalar))
        }
    }

    /// The letters, spaces and digits that are typed as another.
    private static let asTyped: [Unicode.Scalar: Unicode.Scalar] = {
        let typed: [(Unicode.Scalar, [Unicode.Scalar])] = [
            ("\u{0647}", ["\u{0629}", "\u{06C1}", "\u{06D5}"]),
            ("\u{0648}", ["\u{0624}"]),
            ("\u{064A}", ["\u{06CC}", "\u{0649}"]),
            ("\u{0643}", ["\u{06A9}"]),
            ("\u{0627}", ["\u{0622}", "\u{0623}", "\u{0625}", "\u{0671}"]),
            (" ", ["\u{00A0}", "\u{0009}", "\u{000A}"]),
        ]
        let digits = zip(
            "\u{0660}\u{0661}\u{0662}\u{0663}\u{0664}\u{0665}\u{0666}\u{0667}\u{0668}\u{0669}".unicodeScalars
                + "\u{06F0}\u{06F1}\u{06F2}\u{06F3}\u{06F4}\u{06F5}\u{06F6}\u{06F7}\u{06F8}\u{06F9}".unicodeScalars,
            "01234567890123456789".unicodeScalars
        )
        return Dictionary(uniqueKeysWithValues: typed.flatMap { typed, printed in
            printed.map { ($0, typed) }
        } + digits)
    }()

    private static let omittedAlef: Unicode.Scalar = "\u{E000}"

    /// The word of `keys` one letter off a word typed, the most used of them: «rain» for «rian», «مطر» for «مطرر».
    static func nearest(_ typed: String, in keys: [String]) -> String? {
        let word = Array(key(typed))
        guard word.count > 2, !word.contains(" "), !word.contains(where: \.isNumber) else { return nil }
        var uses: [Substring: Int] = [:]
        for key in keys {
            for found in key.split(separator: " ") {
                uses[found, default: 0] += 1
            }
        }
        return uses.filter { !$0.key.unicodeScalars.contains(omittedAlef) && isOneOff(Array($0.key), word) }
            .max { ($0.value, $1.key) < ($1.value, $0.key) }.map { String($0.key) }
    }

    /// The word that `key` is the key of as the texts write it most often, copied with its marks (docs/rules.md,
    /// Rule 3).
    static func written(_ key: String, in texts: some Sequence<String>) -> String? {
        var uses: [String: Int] = [:]
        for text in texts {
            for word in text.split(whereSeparator: { !isOfWord($0) }) where Self.key(String(word)) == key {
                uses[String(word), default: 0] += 1
            }
        }
        return uses.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }

    /// One letter added, left out, changed, or swapped with the next.
    private static func isOneOff(_ word: [Character], _ typed: [Character]) -> Bool {
        guard word != typed, abs(word.count - typed.count) < 2 else { return false }
        let same = zip(word, typed).prefix { $0 == $1 }.count
        let (rest, other) = (word[same...], typed[same...])
        if rest.dropFirst().elementsEqual(other.dropFirst()) || rest.dropFirst().elementsEqual(other)
            || rest.elementsEqual(other.dropFirst())
        {
            return true
        }
        return rest.count == other.count && rest.prefix(2).elementsEqual(other.prefix(2).reversed())
            && rest.dropFirst(2).elementsEqual(other.dropFirst(2))
    }

    /// Whether `text`'s key holds `query`'s, an omitted alef matching an alef or nothing, and a space typed between
    /// words the print joins («يا أيها») matching nothing; where it `joins`, a space in the text too; from a word's
    /// start where `fromWordStart`.
    static func holds(
        _ text: [Unicode.Scalar], _ query: [Unicode.Scalar], joins: Bool = false, fromWordStart: Bool = false
    ) -> Bool {
        func matches(_ start: Int, _ typedStart: Int) -> Bool {
            var (place, typed) = (start, typedStart)
            while typed < query.count {
                guard place < text.count else { return query[typed...].allSatisfy { $0 == " " } }
                if text[place] == omittedAlef {
                    let isTyped = [Unicode.Scalar("\u{0627}"), omittedAlef].contains(query[typed])
                    return isTyped && matches(place + 1, typed + 1) || matches(place + 1, typed)
                }
                if query[typed] == " ", text[place] != " " {
                    typed += 1
                    continue
                }
                if joins, text[place] == " " {
                    place += 1
                    continue
                }
                guard text[place] == query[typed] else { return false }
                place += 1
                typed += 1
            }
            return true
        }
        return text.indices.contains { (!fromWordStart || $0 == 0 || text[$0 - 1] == " ") && matches($0, 0) }
    }

    /// Whether a word of the Arabic holds what was typed, or a word of the translation begins with it.
    static func says(_ word: String, _ typed: String) -> Bool {
        let found = key(word)
        return key(typed).split(separator: " ").contains { part in
            isArabic(String(part))
                ? holds(Array(found.unicodeScalars), Array(part.unicodeScalars))
                : found.hasPrefix(part)
        }
    }

    /// From a few words before the first that holds what was typed, so that it stands in the first line.
    static func excerpt(of text: String, for typed: String) -> String {
        var starts: [String.Index] = []
        text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { _, word, _, _ in
            starts.append(word.lowerBound)
        }
        let first = marks(in: text, for: typed).first
            .flatMap { mark in starts.firstIndex { $0 >= mark.lowerBound } } ?? 0
        return String(text[(first > 6 ? starts[first - 3] : text.startIndex)...])
    }

    /// Where each word of `text` holding part of what was typed stands, whole. An Arabic word holds it anywhere, as its
    /// prefixes come before it; an English one from its start.
    static func marks(in text: String, for typed: String) -> [Range<String.Index>] {
        var marks: [Range<String.Index>] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .byWords) { _, word, _, _ in
            if says(String(text[word]), typed) {
                marks.append(word)
            }
        }
        return marks
    }

    static func isArabic(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x0600 ... 0x06FF).contains($0.value) }
    }

    /// From the sentence that holds what was typed to the end, or the whole text where none does.
    static func fromSentence(of text: String, holding typed: String) -> String {
        guard let first = marks(in: text, for: typed).first else { return text }
        var start = text.startIndex
        let sentences: String.EnumerationOptions = [.bySentences, .substringNotRequired]
        text.enumerateSubstrings(in: text.startIndex..., options: sentences) { _, sentence, _, stop in
            if sentence.contains(first.lowerBound) {
                start = sentence.lowerBound
                stop = true
            }
        }
        return String(text[start...])
    }
}

/// What was typed, as it is looked for in a text keyed by `SearchText.wordsKey`: with or without the spaces between its
/// words; an Arabic word anywhere, as its prefixes come before it; a word of the translation from its start, where
/// «rain» does not find «restrain».
nonisolated struct SearchQuery: Sendable {
    let typed: String
    /// As it is compared.
    let key: String
    private let letters: [Unicode.Scalar]
    private let isArabic: Bool

    init(_ typed: String) {
        self.typed = typed
        key = SearchText.key(typed)
        isArabic = SearchText.isArabic(key)
        letters = Array((isArabic ? key : SearchText.wordsKey(key)).unicodeScalars)
    }

    /// Whether the texts are searched for it: a single letter or a number is in too many.
    var isWord: Bool { key.count > 1 && !key.allSatisfy(\.isNumber) }

    func isIn(_ wordsKey: String) -> Bool {
        !letters.isEmpty && SearchText.holds(
            Array(wordsKey.unicodeScalars), letters, joins: true, fromWordStart: !isArabic
        )
    }
}
