import SwiftUI
import WirdDomain
import WirdUI

/// One line of a Practice's words in its own face, on its own side.
struct PracticeLine: View {
    enum Size {
        /// The words being said, at their largest.
        case largest
        /// Arabic over its translation, in a fixed proportion to it.
        case second
        /// Lifted from its row by a touch and hold.
        case preview
        /// One under the other, in Scroll.
        case scroll
    }

    let line: PracticeWords.Line
    let isQuran: Bool
    let size: Size
    /// What was typed in Search to find it, marked where the words say it.
    var found = ""

    @ScaledMetric(relativeTo: .title) private var translation: CGFloat = 28
    @Environment(\.legibilityWeight) private var weight
    @Environment(\.accessibilityDifferentiateWithoutColor) private var withoutColour
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        spoken
            .frame(maxWidth: .infinity, alignment: .leading)
            .multilineTextAlignment(.leading)
            .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder private var spoken: some View {
        if line.ayat.count > 1 {
            text.accessibilityElement(children: .ignore).accessibilityChildren {
                VStack(spacing: 0) {
                    ForEach(line.ayat.indices, id: \.self) { index in
                        Text(
                            line.kind == .arabic
                                ? ArabicText.languageTagged(line.ayat[index])
                                : AttributedString(line.ayat[index])
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        } else {
            text
        }
    }

    @ViewBuilder private var text: some View {
        switch line.kind {
        case .arabic where isQuran:
            Text(ArabicText.languageTagged(line.text)).font(quranFont)
        case .arabic:
            Text(marked(ArabicText.languageTagged(line.text)))
                .font(font)
                .lineHeight(.multiple(factor: LineScale.arabicLineHeight))
        case .translation:
            Text(marked(AttributedString(line.text))).font(font)
        case .transliteration:
            Text(marked(AttributedString(line.text)))
                .font(.system(size: max(11, translation * LineScale.transliteration)))
                .foregroundStyle(.readingTextSmall)
        case .note where isRightToLeft:
            Text(verbatim: line.text).font(font).lineHeight(.multiple(factor: LineScale.arabicLineHeight))
        case .note:
            Text(verbatim: line.text).font(font)
        }
    }

    private func marked(_ words: AttributedString) -> AttributedString {
        guard !found.isEmpty else { return words }
        var words = words
        words.markInAccent(found, underlined: weight == .bold || withoutColour || contrast == .increased)
        return words
    }

    private var font: Font {
        switch size {
        case .largest: .title.weight(.semibold)
        case .second: .system(size: translation * LineScale.arabic)
        case .preview: .title2.weight(.semibold)
        case .scroll: .title2
        }
    }

    /// One text style up, because its letters sit small.
    private var quranFont: Font {
        switch size {
        case .largest: QuranFace.font(34, relativeTo: .largeTitle)
        case .second: QuranFace.font(fixedSize: translation * LineScale.quran)
        case .preview, .scroll: QuranFace.font(28, relativeTo: .title)
        }
    }

    var isRightToLeft: Bool {
        switch line.kind {
        case .arabic: true
        case .translation, .transliteration: false
        case .note: line.text.direction == .rightToLeft
        }
    }
}

#if DEBUG
    #Preview("A dhikr", traits: .english) {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Program.sample.sampleWords.lines.enumerated(), id: \.offset) { place, line in
                PracticeLine(line: line, isQuran: false, size: place == 0 ? .largest : .second)
            }
        }
        .padding()
    }
#endif
