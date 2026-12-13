import SwiftUI
import WirdDomain
import WirdUI

/// A kept or found āyah by its words, which run out under a fade, and what the list puts at the end.
struct AyahRow<End: View>: View {
    let place: MushafPlace
    /// The words that were found, in place of its opening, and whether they are the Arabic.
    var found: (words: Text, isArabic: Bool)?
    @ViewBuilder let end: End

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let (ayah, page) = (place.ayah, place.page.written(in: locale))
        let words = VStack(alignment: .leading, spacing: 2) {
            if let found {
                Excerpt(words: found.words, lines: 2)
                    .environment(\.layoutDirection, found.isArabic ? .rightToLeft : .leftToRight)
            } else {
                opening.map { Excerpt(words: $0, lines: 2) }
            }
            Text(dotted: "\(ayah.surah.name(in: locale)) \(ayah.ayahInSurah.written(in: locale)) · Page \(page)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilitySortPriority(1)
            if textSize.isAccessibilitySize {
                end.font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if textSize.isAccessibilitySize {
                words
            } else {
                HStack(spacing: 12) {
                    SurahSign(surah: ayah.surah.id).frame(width: 48)
                    words.alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                    end.font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// The translation in English, the Arabic in Arabic, as a quarter opens.
    private var opening: Text? {
        let selection = Selection.quranAyah(ayahID: place.id)
        if corpus.language == .english,
           let translation = corpus.read(
               "An āyah's translation",
               { try $0.quranTranslation(for: selection)?.lines.first }
           )
        {
            return Text(verbatim: translation).font(.body)
        }
        return corpus.read("An āyah") { try $0.quranSpan(for: selection).ayat.first }.map {
            Text(ArabicText.languageTagged($0.displayText)).font(QuranFace.font(20, relativeTo: .body))
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List {
            if let place = SampleApp.english.corpus.place(of: 2255) {
                AyahRow(place: place) { Text(verbatim: "Today") }
            }
        }
    }

    #Preview("Largest text", traits: .largest) {
        List {
            if let place = SampleApp.english.corpus.place(of: 2255) {
                AyahRow(place: place) { Text(verbatim: "Today") }
            }
        }
    }
#endif
