import SwiftUI
import WirdDomain
import WirdUI

/// The basmalah that opens a reading starting a sūrah, above its first āyah: not an āyah and never counted. None before
/// at-Tawbah, and al-Fātiḥah's is its āyah 1.
nonisolated struct Basmalah: Equatable {
    /// Al-Fātiḥah's first āyah as the corpus has it, without the number it closes with.
    let arabic: String
    let spoken: String
    /// Its translation, where the interface is in English.
    let english: String?

    static func opens(_ ayahID: Int) -> Bool {
        Mushaf.beginsSurah(ayahID) && ![1, 9].contains(Mushaf.surah(ofAyah: ayahID))
    }

    static func over(
        _ ayahID: Int, using reader: any CorpusReading, in language: WirdLanguage
    ) throws -> Basmalah? {
        guard opens(ayahID), let ayah = try ayah(using: reader) else { return nil }
        let english = language == .english ? try reader.quranTranslation(for: opening)?.lines.first : nil
        return Basmalah(arabic: ayah.wordsAlone, spoken: ayah.canonicalText, english: english)
    }

    /// Al-Fātiḥah's first āyah, where the words come from.
    static func ayah(using reader: any CorpusReading) throws -> AyahText? {
        try reader.quranSpan(for: opening).ayat.first
    }

    private static let opening = Selection.quranAyah(ayahID: 1001)
}

/// The basmalah centred over the text it opens, in the muṣḥaf's face over its English; the English alone with the
/// Arabic off.
struct BasmalahLine: View {
    let basmalah: Basmalah
    let showsArabic: Bool

    var body: some View {
        let english = basmalah.english
        let hasArabic = showsArabic || english == nil
        VStack(spacing: 4) {
            if hasArabic {
                Text(ArabicText.languageTagged(basmalah.arabic))
                    .font(QuranFace.font(english == nil ? 30 : 24, relativeTo: .title))
                    .accessibilityLabel(Text(ArabicText.languageTagged(basmalah.spoken)))
            }
            if let english {
                Text(verbatim: english).font(hasArabic ? .subheadline : .title3)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private nonisolated extension AyahText {
    /// Its words without the number they close with.
    var wordsAlone: String {
        let closing = displayText.unicodeScalars.reversed().prefix {
            $0.properties.numericType != nil || $0.properties.isWhitespace
        }
        return String(displayText.unicodeScalars.dropLast(closing.count))
    }
}
