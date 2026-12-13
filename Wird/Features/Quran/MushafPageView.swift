import SwiftUI
import WirdDomain
import WirdUI

/// One page where its layout has put everything.
struct MushafPageView: View {
    let page: MushafPage
    let layout: MushafLayout
    let marks: MushafMarks
    /// A touch on an āyah's end sign, or on the page.
    let touch: (AyahText?) -> Void
    let act: (AyahAct, AyahText) -> Void

    var body: some View {
        let groups = { (language: WirdLanguage, ayahID: Int) in
            AyahAct.groups(
                in: language, bookmark: marks.bookmarked.map { $0.contains(ayahID) ? .removeBookmark : .addBookmark }
            )
        }
        let headings = Dictionary(grouping: layout.marks.filter { $0.ayahID == nil }, by: \.row)
        ZStack(alignment: .topLeading) {
            ForEach(headings.keys.sorted(), id: \.self) { row in
                MushafInk(
                    marks: headings[row] ?? [],
                    banner: layout.banners[row],
                    isFaded: marks.fades(layout.ayah(under: row), on: page)
                )
            }
            HeldAyat(page: page, layout: layout, marks: marks, groups: groups, act: act)
                .accessibilityHidden(true)
            SpokenPage(page: page, layout: layout, marks: marks, groups: groups, act: act)
                .allowsHitTesting(false)
        }
        .contentShape(.rect)
        .onTapGesture { place in
            let signed = layout.ayahSigned(at: place)
            touch(page.ayat.first { $0.id == signed })
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// A line of a sūrah's name or basmala, which is not text to anyone but the eye.
private struct MushafInk: View {
    private static let reach: CGFloat = 12

    let marks: [MushafLayout.Mark]
    let banner: CGRect?
    let isFaded: Bool

    var body: some View {
        let frame = marks.frame.union(banner ?? .null).insetBy(dx: -Self.reach, dy: -Self.reach)
        Canvas { context, _ in
            let colours = PageInk(on: context.environment.groundColour)
            let ink = Color(isFaded ? colours.read : colours.text).resolve(in: context.environment).cgColor
            context.withCGContext { page in
                page.translateBy(x: -frame.minX, y: -frame.minY)
                if let banner {
                    SurahFrame.warsh.stroke(in: banner, on: page, ink: ink)
                }
                marks.draw(in: page, ink: ink)
            }
        }
        .frame(width: frame.width, height: frame.height)
        .offset(x: frame.minX, y: frame.minY)
        .accessibilityHidden(true)
    }
}

/// The page for VoiceOver: each āyah one stop over all its lines, in the corpus's own words.
private struct SpokenPage: View {
    let page: MushafPage
    let layout: MushafLayout
    let marks: MushafMarks
    let groups: (WirdLanguage, Int) -> [[AyahAct]]
    let act: (AyahAct, AyahText) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale
    @Environment(\.heardAyah) private var heard
    @AccessibilityFocusState private var focused: Int?

    var body: some View {
        ForEach(layout.headings) { heading in
            stop(over: [heading.frame], saying: ArabicText.languageTagged(words(of: heading)))
                .accessibilityAddTraits(heading.surah == nil ? [] : .isHeader)
                .accessibilitySortPriority(priority(of: heading.frame))
        }
        ForEach(page.ayat) { ayah in
            let bands = layout.bands(of: ayah.id)
            stop(over: bands, saying: ArabicText.languageTagged(ayah.canonicalText))
                .accessibilityValue(value(of: ayah))
                .accessibilityFocused($focused, equals: ayah.id)
                .accessibilityActions {
                    ForEach(groups(corpus.language, ayah.id).flatMap(\.self).reversed(), id: \.self) { act in
                        Button { self.act(act, ayah) } label: { Text(act.title) }
                    }
                }
                .accessibilitySortPriority(priority(of: bands.first ?? .zero))
        }
        .onChange(of: focused) {
            if let focused {
                heard.wrappedValue = focused
            }
        }
        .onChange(of: heard.wrappedValue, initial: true) {
            if let heard = heard.wrappedValue, page.ayat.contains(where: { $0.id == heard }) {
                focused = heard
            }
        }
    }

    private func value(of ayah: AyahText) -> Text {
        let number = Text(verbatim: Numerals.string(ayah.ayahInSurah, in: locale))
        let placed = marks.stopped == ayah.id ? Text("\(number), \(Text("You’re here"))") : number
        return marks.bookmarked?.contains(ayah.id) == true ? Text("\(placed), \(Text("Bookmarked"))") : placed
    }

    private func stop(over bands: [CGRect], saying words: AttributedString) -> some View {
        Path { $0.addRects(bands) }
            .fill(.clear)
            .contentShape(.accessibility, Path { $0.addRects(bands) })
            .accessibilityElement()
            .accessibilityLabel(Text(words))
    }

    /// From the top down, and on one line from the right.
    private func priority(of band: CGRect) -> Double {
        Double(band.maxX) / 10000 - Double(band.minY)
    }

    private func words(of heading: MushafLayout.Heading) -> String {
        let words = if let surah = heading.surah {
            corpus.read("A sūrah's name") { try $0.surahReference(surahID: surah)?.arabicName }
        } else {
            corpus.read("The basmala") { try Basmalah.ayah(using: $0)?.canonicalText }
        }
        return words ?? ""
    }
}
