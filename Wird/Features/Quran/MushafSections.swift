import SwiftUI
import WirdDomain

enum MushafList {
    case surahs
    case juz
}

/// The whole Qurʾān in one box a juzʾ, each folding under its heading.
struct MushafSections: View {
    /// A sūrah or a quarter, to scroll to. A juzʾ goes by its bare number.
    struct RowID: Hashable {
        let number: Int
    }

    let list: MushafList
    /// In Contents, the place the reader is at. Every juzʾ starts open there, so that its row is seen, and what is
    /// folded is not kept.
    var here: MushafPlace?
    let open: (MushafPlace) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(FoldedJuz.self) private var kept
    @Environment(\.locale) private var locale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var ring: CGFloat = 28

    @State private var foldedHere: Set<Int> = []

    var body: some View {
        ForEach(Mushaf.juz, id: \.self) { juz in
            switch list {
            case .surahs:
                let surahs = corpus.parts.surahs(inJuz: juz)
                if !surahs.isEmpty {
                    section(juz, pages: nil) {
                        ForEach(surahs) { surah in
                            PlaceButton(place: surah.start) { open(surah.start) } label: { surahRow(surah) }
                                .id(RowID(number: surah.id))
                        }
                    }
                }
            case .juz:
                let quarters = corpus.parts.quarters(inJuz: juz)
                if !quarters.isEmpty {
                    section(juz, pages: pages(of: juz)) {
                        let current = here.flatMap { here in
                            quarters.last { $0.start.id <= here.id && here.juz == juz }
                        }
                        ForEach(quarters) { quarter in
                            PlaceButton(place: quarter.start) { open(quarter.start) } label: {
                                QuarterRow(quarter: quarter, here: quarter.id == current?.id ? youAreHere : nil)
                            }
                            .id(RowID(number: quarter.id))
                        }
                    }
                }
            }
        }
    }

    private func pages(of juz: Int) -> String? {
        corpus.pages(ofJuz: juz).map {
            String(localized: "Pages \($0.lowerBound.written(in: locale))–\($0.upperBound.written(in: locale))")
        }
    }

    private func fold(_ juz: Int) {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) {
            if here == nil {
                kept.toggle(juz, in: list)
            } else {
                foldedHere.formSymmetricDifference([juz])
            }
        }
    }

    private func section(_ juz: Int, pages: String?, @ViewBuilder rows: () -> some View) -> some View {
        let isFolded = here == nil ? kept.holds(juz, in: list) : foldedHere.contains(juz)
        let name = String(localized: "Juzʾ \(juz.written(in: locale))")
        return VStack(spacing: 6) {
            Button { fold(juz) } label: { heading(name, pages: pages, isFolded: isFolded) }
                .buttonStyle(.plain)
                .accessibilityRepresentation {
                    Expandable(
                        words: pages.map { "\(name), \($0)" } ?? name, isOpen: !isFolded, traits: [.button, .header]
                    ) { fold(juz) }
                }
            if !isFolded {
                RowsBox(wordsStart: 28 + (list == .surahs ? 48 : ring), rows: rows)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .clipped()
        .geometryGroup()
        .padding(.horizontal, 16)
    }

    private func heading(_ name: String, pages: String?, isFolded: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            let layout = textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                Text(verbatim: name)
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                pages.map(Text.init(verbatim:))
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)
            }
            Image(systemName: "chevron.down")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.secondary)
                .rotationEffect(.degrees(isFolded ? -90 : 0))
                .accessibilityHidden(true)
        }
        .frame(minHeight: 28)
        .contentShape(.rect)
    }

    private func surahRow(_ surah: MushafSurah) -> some View {
        SurahRow(surah: surah.surah, detail: detail(of: surah)) {
            Text(verbatim: surah.id.written(in: locale))
        }
    }

    /// In the tab how long it is, and in Contents where it begins.
    private func detail(of surah: MushafSurah) -> Text {
        let length = String(localized: "\(surah.surah.ayahCount) āyāt")
        guard let here else { return Text(verbatim: length) }
        if surah.id == here.ayah.surah.id {
            return youAreHere ?? Text(verbatim: length)
        }
        return Text(dotted: "\(length) · Page \(surah.start.page.written(in: locale))")
    }

    private var youAreHere: Text? {
        here.map { Text("You’re here, page \($0.page.written(in: locale))").foregroundStyle(.tint) }
    }
}
