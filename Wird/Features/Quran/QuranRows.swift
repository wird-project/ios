import SwiftUI
import WirdDomain
import WirdUI

/// A quarter by its opening words, which run out under a fade.
struct QuarterRow: View {
    let quarter: MushafQuarter
    /// Says that the reader is in it, in place of where it starts.
    var here: Text?

    @Environment(\.locale) private var locale

    var body: some View {
        let start = quarter.start
        let fraction = quarter.fraction
        let ayah = "\(start.ayah.surah.name(in: locale)) \(start.ayah.ayahInSurah.written(in: locale))"
        let hizb = String(localized: "Ḥizb \(quarter.hizb.written(in: locale))")
        let percent = String(localized: "\(Int(fraction * 100).written(in: locale)) percent")
        HStack(spacing: 12) {
            Ring(fraction, done: Text(verbatim: ""), number: Numerals.string(quarter.hizb, in: locale), width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                FadingLine { opening }
                (here ?? Text(dotted: "\(ayah) · Page \(start.page.written(in: locale))"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilitySortPriority(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(dotted: "\(hizb) · \(percent)"))
    }

    @ViewBuilder private var opening: some View {
        if let translation = quarter.translation {
            Text(verbatim: translation).font(.body)
        } else {
            Text(ArabicText.languageTagged(quarter.arabic)).font(QuranFace.font(20, relativeTo: .body))
        }
    }
}

struct NoBookmarks: View {
    var body: some View {
        ContentUnavailableView(
            "No Bookmarks", systemImage: "bookmark",
            description: Text("To come back to an āyah, choose Add Bookmark.")
        )
    }
}

/// Rows in one box, with a line between each two.
struct RowsBox<Rows: View>: View {
    /// Where the words of a row begin, which is where the lines do.
    let wordsStart: CGFloat
    @ViewBuilder let rows: Rows

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: rows) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id {
                        Divider().padding(.leading, textSize.isAccessibilitySize ? 16 : wordsStart)
                    }
                    row
                }
            }
        }
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: Corner.card))
    }
}

/// A row of such a box, which opens its place. In a share those outside it stand greyed.
struct PlaceButton<Label: View>: View {
    let place: MushafPlace
    let open: () -> Void
    @ViewBuilder let label: Label

    @Environment(\.goesOnlyTo) private var bounds

    var body: some View {
        let isOutside = bounds?.contains(place.id) == false
        Button(action: open) {
            label
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .contentShape(.rect)
                .opacity(isOutside ? 0.4 : 1)
        }
        .buttonStyle(.plain)
        .disabled(isOutside)
    }
}
