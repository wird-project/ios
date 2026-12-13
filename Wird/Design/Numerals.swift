import Foundation

/// Numbers in the digits of the reader's language and region.
nonisolated enum Numerals {
    /// How a number is written outside sacred text, with no mark between thousands.
    static func chrome(in base: Locale) -> IntegerFormatStyle<Int> {
        IntegerFormatStyle<Int>()
            .grouping(.never)
            .locale(base)
    }

    static func string(_ value: Int, in base: Locale) -> String {
        value.formatted(chrome(in: base))
    }

    /// Reads a whole number from whichever digit set the reader's keyboard offered, ignoring what is not a digit.
    static func value(_ typed: String) -> Int? {
        let digits = typed.compactMap { character -> Character? in
            guard let digit = character.wholeNumberValue, (0 ... 9).contains(digit) else { return nil }
            return Character(String(digit))
        }
        guard !digits.isEmpty else { return nil }
        return Int(String(digits)) ?? .max
    }
}

nonisolated extension Int {
    /// In the digits of the reader's language, outside sacred text.
    func written(in locale: Locale) -> String {
        Numerals.string(self, in: locale)
    }
}
