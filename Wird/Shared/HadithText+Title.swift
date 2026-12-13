import Foundation
import WirdDomain

extension HadithText {
    /// «Sahih Muslim 2691», in the reader's language and digits where the work has a name in it.
    func title(in locale: Locale) -> String {
        let (title, number) = work
        let name = String(localized: String.LocalizationValue(title))
        return "\(name) \(Int(number).map { Numerals.string($0, in: locale) } ?? number)"
            .trimmingCharacters(in: .whitespaces)
    }
}
