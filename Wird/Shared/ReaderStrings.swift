import Foundation
import WirdDomain

/// The catalog's words in the language of a locale, whatever language the app runs in: the first screen shows its verse
/// in two, and a test reads both.
nonisolated struct ReaderStrings {
    let language: WirdLanguage
    let locale: Locale

    private let bundle: Bundle

    init(_ locale: Locale) {
        self.locale = locale
        language = locale.language.languageCode.flatMap { WirdLanguage(rawValue: $0.identifier) } ?? .english
        bundle = Bundle.main.path(forResource: language.rawValue, ofType: "lproj")
            .flatMap(Bundle.init(path:)) ?? .main
    }

    func string(_ value: String.LocalizationValue) -> String {
        String(localized: value, bundle: bundle, locale: locale)
    }
}
