import Foundation
import Testing
@testable import Wird

private nonisolated let arabic = Locale(identifier: "ar_SA")

private nonisolated let everyLocaleTheChromeMustAgreeWith = [
    Locale(identifier: "ar_SA"),
    Locale(identifier: "en_US"),
    Locale(identifier: "ar_SA-u-nu-latn"),
    Locale(identifier: "en_US-u-nu-arab"),
]

private nonisolated let values = [0, 33, 100, 114, 286, 1000]

struct NumeralsTests {

    /// Chrome numbers must set the same digits a catalog plural would, in every locale and
    /// under any pinned numbering system — otherwise one line of a screen disagrees with the next.
    @Test(arguments: everyLocaleTheChromeMustAgreeWith)
    func chromeNumbersMatchWhatACatalogPluralWouldSet(locale: Locale) {
        for value in values {
            let asAPluralWould = value.formatted(
                IntegerFormatStyle<Int>().grouping(.never).locale(locale)
            )
            #expect(Numerals.string(value, in: locale) == asAPluralWould, "\(locale.identifier) \(value)")
            #expect(value.formatted(Numerals.chrome(in: locale)) == Numerals.string(value, in: locale))
        }
    }

    @Test func aPinnedNumberingSystemDecidesWhichDigitsAppear() {
        #expect(
            Numerals.string(100, in: Locale(identifier: "en_US")) == "100",
            "a Latin locale sets Latin digits"
        )
        #expect(
            Numerals.string(100, in: arabic) != "100",
            "an Arabic locale would otherwise set Arabic-Indic digits — the premise of the pinning"
        )

        let arabicWithLatinDigits = Numerals.string(286, in: Locale(identifier: "ar_SA-u-nu-latn"))
        #expect(arabicWithLatinDigits == "286")
        #expect(arabicWithLatinDigits.allSatisfy { $0.isASCII && $0.isNumber })

        let englishWithArabicIndicDigits = Numerals.string(286, in: Locale(identifier: "en_US-u-nu-arab"))
        #expect(englishWithArabicIndicDigits.count == 3)
        #expect(
            englishWithArabicIndicDigits.unicodeScalars.allSatisfy { (0x0660 ... 0x0669).contains($0.value) },
            "the arab numbering system set '\(englishWithArabicIndicDigits)' outside the Arabic-Indic block"
        )
    }

    @Test func aTypedNumberIsReadFromEitherDigitSetAndSurvivesWhatTheKeypadCannotSend() {
        #expect(Numerals.value("100") == 100)
        #expect(Numerals.value("١٠٠") == 100)
        #expect(Numerals.value("۱۰۰") == 100)
        #expect(Numerals.value("33") == 33)
        #expect(Numerals.value("٣٣") == 33)

        #expect(Numerals.value("1,000") == 1000)
        #expect(Numerals.value(" 7 ") == 7)
        #expect(Numerals.value("12abc") == 12)
        #expect(Numerals.value("٠٥") == 5)
    }

    @Test func anEmptyFieldReadsAsNoValueRatherThanZero() {
        #expect(Numerals.value("") == nil)
        #expect(Numerals.value("   ") == nil)
        #expect(Numerals.value("abc") == nil)
        #expect(Numerals.value("0") == 0)
    }

    @Test func aNumberTooWideToHoldSaturatesRatherThanOverflows() {
        #expect(Numerals.value(String(repeating: "9", count: 40)) == .max)
    }

    @Test func whatTheChromeWritesIsWhatTheFieldReadsBack() {
        for locale in everyLocaleTheChromeMustAgreeWith {
            for value in [1, 33, 100, 1000] {
                #expect(Numerals.value(Numerals.string(value, in: locale)) == value)
            }
        }
    }
}
