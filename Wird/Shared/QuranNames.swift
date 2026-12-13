import SwiftUI
import WirdDomain

extension SurahReference {
    func name(in locale: Locale) -> String {
        locale.language.languageCode == .arabic ? arabicName : nameSimple
    }
}

extension AyahReference {
    /// «Al‑Baqarah 142 to 252», or «Al-Fātiḥah 1 to Al‑Baqarah 141» across sūrahs.
    func range(to end: AyahReference, in locale: Locale) -> String {
        let (first, last) = (Numerals.string(ayahInSurah, in: locale), Numerals.string(end.ayahInSurah, in: locale))
        let from = surah.name(in: locale)
        guard end.id != id else { return "\(from) \(first)" }
        // Formatted without isolates: set inside another line, an isolated range is laid out left to right.
        guard end.surah.id != surah.id else {
            return String(format: String(localized: "%@ %@ to %@", locale: locale), from, first, last)
        }
        return String(
            format: String(localized: "%@ %@ to %@ %@", locale: locale),
            from,
            first,
            end.surah.name(in: locale),
            last
        )
    }
}

extension Text {
    /// A line shown with «·» between its parts and spoken with commas.
    init(dotted line: String.LocalizationValue) {
        let line = String(localized: line)
        self = Text(verbatim: line).accessibilityLabel(Text(verbatim: line.replacing(" · ", with: ", ")))
    }
}
