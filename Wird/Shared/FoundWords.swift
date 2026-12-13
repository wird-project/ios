import SwiftUI
import WirdDomain
import WirdUI

/// A found āyah: where it stands, then two lines from the one holding the word, the found words marked.
struct HitRow: View {
    let hit: QuranSearch.Hit
    let typed: String
    /// «Al-Baqarah 2:58» where no heading names the sūrah.
    var namesSurah = false

    @Environment(\.locale) private var locale
    @Environment(\.underlinesFound) private var underlinesFound

    var body: some View {
        let ayah = hit.ayah.place.ayah
        VStack(alignment: .leading, spacing: 2) {
            Group {
                if namesSurah {
                    let (surah, number) = (
                        Numerals.string(ayah.surah.id, in: locale),
                        Numerals.string(ayah.ayahInSurah, in: locale)
                    )
                    Text("quran.ayah-ref \(ayah.surah.name(in: locale)) \(surah) \(number)")
                } else if locale.language.languageCode == .arabic {
                    Text("Āyah \(Numerals.string(ayah.ayahInSurah, in: locale))")
                } else {
                    Text(verbatim: ayah.verseKey)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            Excerpt(
                words: hit.excerpt(for: typed, underlined: underlinesFound),
                lines: 2
            )
            .environment(\.layoutDirection, hit.isArabic ? .rightToLeft : .leftToRight)
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension QuranSearch.Hit {
    /// From a few words before the first that was found, so that it is in the first line, the found words marked.
    func excerpt(for typed: String, underlined: Bool) -> Text {
        var words = AttributedString(SearchText.excerpt(of: text, for: typed))
        if isArabic {
            words.font = QuranFace.font(20, relativeTo: .title3)
            words.languageIdentifier = "ar"
        }
        words.mark(typed, isArabic: isArabic, underlined: underlined)
        return Text(words)
    }
}

extension EnvironmentValues {
    /// Whether a found word is underlined as well: its colour or its weight alone would not show it.
    var underlinesFound: Bool {
        legibilityWeight == .bold || accessibilityDifferentiateWithoutColor || colorSchemeContrast == .increased
    }
}

extension AttributedString {
    /// Every form of the found word marked: the accent underlined in Arabic, bold in a translation, underlined too
    /// where colour or weight alone would not show it.
    mutating func mark(_ typed: String, isArabic: Bool, underlined: Bool) {
        for range in found(typed) {
            if isArabic {
                self[range].foregroundColor = .accentColor
                self[range].underlineStyle = .single
            } else {
                self[range].inlinePresentationIntent = .stronglyEmphasized
                if underlined {
                    self[range].underlineStyle = .single
                }
            }
        }
    }

    /// On a text's own page the found word takes the accent alone, as its words in the hadith do: one mark on the page,
    /// underlined where colour alone would not show it.
    mutating func markInAccent(_ typed: String, underlined: Bool) {
        for range in found(typed) {
            self[range].foregroundColor = .accentColor
            if underlined {
                self[range].underlineStyle = .single
            }
        }
    }

    private func found(_ typed: String) -> [Range<AttributedString.Index>] {
        SearchText.marks(in: String(characters), for: typed).compactMap { mark in
            guard let lower = AttributedString.Index(mark.lowerBound, within: self),
                  let upper = AttributedString.Index(mark.upperBound, within: self) else { return nil }
            return lower ..< upper
        }
    }
}
