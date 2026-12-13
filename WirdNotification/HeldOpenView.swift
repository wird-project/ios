import CoreText
import SwiftUI
import WirdUI

/// The Program held open: its name and time, then every text as the reading screen shows it.
struct HeldOpenView: View {
    let name: String
    let time: String
    let texts: [HeldText]
    let isRightToLeft: Bool

    @AppStorage(SettingKey.textSize, store: HeldOpen.settings) private var steps = TextSize.system
    @Environment(\.dynamicTypeSize) private var inherited

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name).font(.title2.weight(.semibold))
                    Text(verbatim: time).font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(EdgeInsets(top: 22, leading: 20, bottom: 8, trailing: 20))
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                ForEach(texts.indices, id: \.self) { index in
                    if index > 0 {
                        Divider().padding(.horizontal, 12)
                    }
                    if let named = texts[index].named {
                        NamedReading(named: named).padding(20)
                    } else {
                        HeldWords(text: texts[index]).padding(20)
                    }
                }
            }
        }
        .dynamicTypeSize(inherited.shifted(by: steps))
        // The system background, as iOS fills the panel where it stretches past its ends.
        .background(Color(.systemBackground))
        .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
    }
}

/// A Qurʾān passage longer than one printed page, named, to be read in the app.
private struct NamedReading: View {
    let named: HeldText.Named

    @ScaledMetric(relativeTo: .largeTitle) private var signSize: CGFloat = 34

    var body: some View {
        HStack(spacing: 14) {
            if let sign = named.sign.flatMap(SurahGlyph.text), let face = Self.signs {
                Text(verbatim: sign)
                    .font(Font(CTFontCreateWithGraphicsFont(face, signSize, nil, nil)))
                    .fixedSize()
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: named.reading).font(.title3.weight(.semibold))
                if let part = named.part {
                    Text(verbatim: part)
                }
                Text(verbatim: named.pages).font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    /// The sūrahs' names as the print writes them, from the app's own face.
    private static let signs = CGDataProvider(url: NotificationViewController.app
        .appending(path: SurahGlyph.resourceName + ".woff2") as CFURL)
        .flatMap(CGFont.init)
}

private struct HeldWords: View {
    let text: HeldText

    @AppStorage(SettingKey.arabic, store: HeldOpen.settings) private var arabic = true
    @AppStorage(SettingKey.translation, store: HeldOpen.settings) private var translation = true
    @AppStorage(SettingKey.transliteration, store: HeldOpen.settings) private var transliteration = true
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 28

    var body: some View {
        let lines = shown
        let main = lines.firstIndex { $0.kind == .translation } ?? 0
        VStack(alignment: .leading, spacing: 12) {
            ForEach(lines.indices, id: \.self) { index in
                line(lines[index], isMain: index == main)
            }
            if let failed = text.failed {
                Text(verbatim: failed).foregroundStyle(.secondary)
            }
            if let count = text.count {
                Text(verbatim: count).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Which lines the reader wants. The Arabic stands where there is no translation to show.
    private var shown: [HeldText.Line] {
        let hasTranslation = translation && text.lines.contains { $0.kind == .translation }
        return text.lines.filter { line in
            switch line.kind {
            case .arabic: arabic || !hasTranslation
            case .translation: translation
            case .transliteration: transliteration
            case .note: true
            }
        }
    }

    private func line(_ line: HeldText.Line, isMain: Bool) -> some View {
        let isRightToLeft = line.kind == .arabic || line.kind == .note && line.text.direction == .rightToLeft
        return Group {
            switch line.kind {
            case .arabic where text.isQuran:
                Text(ArabicText.languageTagged(line.text))
                    .font(
                        isMain
                            ? QuranFace.font(34, relativeTo: .largeTitle)
                            : QuranFace.font(fixedSize: size * LineScale.quran)
                    )
            case .arabic:
                Text(ArabicText.languageTagged(line.text)).font(font(isMain))
                    .lineHeight(.multiple(factor: LineScale.arabicLineHeight))
            case .transliteration:
                Text(verbatim: line.text).font(.system(size: max(11, size * LineScale.transliteration)))
                    .foregroundStyle(.secondary)
            case .note where isRightToLeft:
                Text(verbatim: line.text).font(font(isMain)).lineHeight(.multiple(factor: LineScale.arabicLineHeight))
            case .translation, .note:
                Text(verbatim: line.text).font(font(isMain))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
        .environment(\.layoutDirection, isRightToLeft ? .rightToLeft : .leftToRight)
    }

    private func font(_ isMain: Bool) -> Font {
        isMain ? .title.weight(.semibold) : .system(size: size * LineScale.arabic)
    }
}

#if DEBUG
    #Preview("A dhikr", traits: .sizeThatFitsLayout) {
        HeldOpenView(
            name: "After the prayer", time: "Until Asr · 15:21",
            texts: [
                HeldText(isQuran: false, lines: [
                    HeldText.Line(kind: .transliteration, text: "Transliteration"),
                    HeldText.Line(kind: .translation, text: "The translation, as the compilation gives it."),
                ], count: "3 times"),
                HeldText(isQuran: false, lines: [HeldText.Line(kind: .note, text: "A Note")], count: nil),
            ],
            isRightToLeft: false
        )
    }

    #Preview("What didn’t open, at the largest text", traits: .sizeThatFitsLayout) {
        HeldOpenView(
            name: "Morning", time: "Until Dhuhr · 12:18",
            texts: [HeldText(isQuran: false, lines: [], count: nil, failed: "This text didn’t open.")],
            isRightToLeft: false
        )
        .dynamicTypeSize(.accessibility5)
    }
#endif
