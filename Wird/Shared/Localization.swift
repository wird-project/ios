import SwiftUI
import WirdDomain

nonisolated extension WirdLanguage {
    static var app: WirdLanguage {
        Bundle.main.preferredLocalizations.first
            .flatMap { Locale(identifier: $0).language.languageCode?.identifier }
            .flatMap(WirdLanguage.init(rawValue:)) ?? .english
    }

    var locale: Locale {
        var components = Locale.Components(locale: .autoupdatingCurrent)
        var language = Locale.Language.Components(identifier: rawValue)
        language.region = components.languageComponents.region
        components.languageComponents = language
        return Locale(components: components)
    }

    /// The website's pages in this language.
    var site: String { "https://wird-project.com/\(rawValue)" }

    var layoutDirection: LayoutDirection {
        locale.language.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }
}
