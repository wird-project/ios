import SwiftUI
import WirdUI

/// The second sentence of ar-Raʿd 13:28, the one place where part of an āyah stands in the app's own texts (Rule 3 of
/// `docs/rules.md`).
enum WelcomeVerse {
    static let arabic = ReaderStrings(Locale(identifier: "ar")).string("welcome-verse")
    static let english = ReaderStrings(Locale(identifier: "en")).string("welcome-verse")

    /// English gives the sūrah's number too.
    static func reference(in locale: Locale) -> String {
        let surah = ReaderStrings(locale).string("welcome-verse.surah")
        let ayah = Numerals.string(28, in: locale)
        return locale.language.languageCode == .arabic
            ? "\(surah) \(ayah)"
            : "\(surah) \(Numerals.string(13, in: locale)):\(ayah)"
    }
}

/// The first open's first screen: the verse that says what the app is for.
struct VerseView: View {
    let next: () -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var scale = 1.0

    var body: some View {
        let isArabic = locale.language.languageCode == .arabic
        let size: CGFloat = textSize.isAccessibilitySize ? 34 : 44
        OpeningPage(
            picture: "welcome-valley",
            wash: Color(hex: 0x5C3E3A),
            next: next
        ) {
            Text(ArabicText.languageTagged(WelcomeVerse.arabic))
                .font(QuranFace.font(size, relativeTo: .largeTitle))
                .lineHeight(.multiple(factor: textSize.isAccessibilitySize ? 1.7 : 1.45))
                .frame(width: size * scale * 5.6)
                .frame(maxWidth: .infinity)
                .modifier(StepFocus(step: .welcome))
            VStack(spacing: 6) {
                if !isArabic {
                    Text(verbatim: WelcomeVerse.english)
                }
                Text(verbatim: WelcomeVerse.reference(in: locale))
                    .font(.subheadline)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        }
        .multilineTextAlignment(.center)
    }
}

/// «A wird is the portion you keep»: the word the app is named for.
struct WirdWordView: View {
    let next: () -> Void

    var body: some View {
        OpeningPage(
            picture: "welcome-garden",
            wash: Color(hex: 0x283E20),
            next: next
        ) {
            Text("A wird is the portion you keep")
                .stepTitle(.wird)
            Text("""
            In Arabic, a wird is the remembrance and Qur’an a person sets for themselves and keeps to, even if it is \
            little.
            """)
            BeforeGoingOn()
        }
    }
}

/// What Continue agrees to: the Qurʾān's download, with its size, and the Terms of Use.
private struct BeforeGoingOn: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let strings = ReaderStrings(locale)
        // No line ends between the number and its unit.
        let size = QuranDownload.size(in: strings.language).formatted(.byteCount(style: .file).locale(locale))
            .replacing(" ", with: "\u{A0}")
        VStack(alignment: .leading, spacing: 6) {
            Text("When you continue, Wird downloads the Qur’an, about \(size), so you can read it offline.")
            Text("By continuing, you agree to the \(terms(strings)).")
        }
        .font(.footnote)
        .padding(.top, 10)
    }

    private func terms(_ strings: ReaderStrings) -> Text {
        var terms = AttributedString(strings.string("Terms of Use"))
        terms.link = URL(string: "\(strings.language.site)/terms")
        terms.underlineStyle = .single
        return Text(terms)
    }
}

/// A picture that fills the screen, the same by day and by night, words at its foot and a white Continue.
private struct OpeningPage<Words: View>: View {
    let picture: String
    let wash: Color
    let next: () -> Void
    @ViewBuilder let words: Words

    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .body) private var gap = 6.0

    var body: some View {
        StepPage(startsHigh: false) { _, height in
            OpeningGround(picture: picture, wash: wash, words: height)
        } content: { _, _ in
            VStack(alignment: .leading, spacing: locale.language.languageCode == .arabic ? gap * 5 / 3 : gap) {
                words
            }
            .foregroundStyle(.white)
        }
        .modifier(StepButton(title: "Continue", isEnabled: true, action: next))
        .environment(\.colorScheme, .dark)
        .tint(.white)
    }
}

/// The picture, a shade of its sky behind the lines, and a wash of its own colour behind the words.
private struct OpeningGround: View {
    let picture: String
    let wash: Color
    let words: CGFloat

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        GeometryReader { page in
            let whole = page.size.height + page.safeAreaInsets.top + page.safeAreaInsets.bottom
            let top = whole - page.safeAreaInsets.bottom - 16 - words
            let isLarge = textSize.isAccessibilitySize
            let start = isLarge ? max(0, top - 60) : min(whole * 560 / 874, top - 8)
            let stops: [(at: CGFloat, opacity: Double)] = isLarge
                ? [(0, 0), (60 / (whole - start), 0.62), (0.6, 0.78), (1, 0.9)]
                : [(0, 0), (0.21, 0.4), (0.45, 0.64), (0.73, 0.78), (1, 0.9)]
            ZStack(alignment: .top) {
                Color.clear.overlay { Image(decorative: picture).resizable().scaledToFill() }.clipped()
                LinearGradient(stops: [(0, 0.56), (0.39, 0.47), (0.63, 0.2), (1, 0)].map {
                    .init(color: Color(hex: 0x1C3252).opacity($0.1), location: $0.0)
                }, startPoint: .top, endPoint: .bottom)
                    .frame(height: 190)
                LinearGradient(
                    stops: stops.map { .init(color: wash.opacity($0.opacity), location: $0.at) }, startPoint: .top,
                    endPoint: .bottom
                )
                .padding(.top, start)
            }
            .frame(height: whole)
            .offset(y: -page.safeAreaInsets.top)
        }
        .accessibilityIgnoresInvertColors()
        .accessibilityHidden(true)
    }
}

#Preview("The verse") {
    VerseView {}
}

#Preview("What a wird is") {
    WirdWordView {}
}
