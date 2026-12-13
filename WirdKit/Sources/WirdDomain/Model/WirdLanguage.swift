import Foundation

/// The languages the app and the corpus are in.
public enum WirdLanguage: String, CaseIterable, Identifiable, Sendable {
    case arabic = "ar"
    case english = "en"

    public var id: String { rawValue }

    /// The language's name in the language itself.
    public var endonym: String {
        Locale(identifier: rawValue).localizedString(forLanguageCode: rawValue) ?? rawValue
    }
}
