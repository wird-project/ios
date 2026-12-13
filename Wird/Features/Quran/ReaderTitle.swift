import SwiftUI
import WirdDomain

/// What the muṣḥaf's bar says: where the reader is, and how far that is.
struct ReaderTitle: Equatable {
    /// The Program's name in a share, else the sūrah and juzʾ.
    let name: String
    let detail: String
    let fraction: Double

    /// `looked` names the āyāt looked up, while the reader is at them.
    init(
        at place: MushafPlace, byPages: Bool, share: ShareReading?, isEnded: Bool, looked: String? = nil,
        in locale: Locale
    ) {
        if let share {
            let count = share.pages.count
            let page = min(max(place.page - share.pages.lowerBound + 1, 1), count)
            name = share.opening.program.name(in: locale)
            fraction = Double(page) / Double(count)
            detail = if isEnded, share.isKhatm, share.ayat.upperBound == share.range.ayat.last?.id {
                String(localized: "Khatm complete", locale: locale)
            } else if place.page < share.pages.lowerBound {
                String(localized: "Page \(place.page.written(in: locale))", locale: locale)
            } else {
                String(localized: "Page \(page.written(in: locale)) of \(count.written(in: locale))", locale: locale)
            }
            return
        }
        let surah = place.ayah.surah
        name = String(
            localized: "\(looked ?? surah.name(in: locale)) · Juzʾ \(place.juz.written(in: locale))",
            locale: locale
        )
        if byPages {
            fraction = Double(place.page) / Double(Mushaf.pages.upperBound)
            detail = String(
                localized: "Page \(place.page.written(in: locale)) of \(Mushaf.pages.count.written(in: locale))",
                locale: locale
            )
        } else {
            fraction = Double(place.ayah.ayahInSurah) / Double(surah.ayahCount)
            let (ayah, count) = (place.ayah.ayahInSurah.written(in: locale), surah.ayahCount.written(in: locale))
            detail = String(localized: "Āyah \(ayah) of \(count)", locale: locale)
        }
    }

    /// The name with commas where the eye has «·».
    var spokenName: String { name.replacing(" · ", with: ", ") }
}

/// The title in the muṣḥaf's bar, over how far it is.
struct ReaderTitleView: View {
    let title: ReaderTitle

    var body: some View {
        let name = Text(verbatim: title.name)
        let detail = Text(verbatim: title.detail)
        VStack(spacing: 4) {
            name
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .accessibilityLabel(Text(verbatim: title.spokenName))
            ProgressLine(fraction: title.fraction)
                .accessibilityHidden(true)
            detail
                .font(.caption)
                .foregroundStyle(.readingTextSmall)
                .monospacedDigit()
        }
        .dynamicTypeSize(...DynamicTypeSize.large)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityShowsLargeContentViewer {
            name
            detail
        }
    }
}
