import SwiftUI
import WirdDomain

/// The sūrah's name as the print writes it, which stands for the sūrah as a picture does.
struct SurahSign: View {
    let surah: Int

    @Environment(MushafFace.self) private var faces
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 24

    var body: some View {
        if let face = faces.surahNames(size: size) {
            Text(verbatim: MushafFace.header(surah: surah))
                .font(Font(face))
                .lineLimit(1)
                .fixedSize()
                .accessibilityHidden(true)
                .accessibilityIgnoresInvertColors()
        }
    }
}

/// A sūrah's sign, its name over a second line, and what the list puts at the end.
struct SurahRow<Detail: View, End: View>: View {
    let surah: SurahReference
    /// A juzʾ, ḥizb or page named in place of the sūrah it begins in.
    var title: String?
    let detail: Detail
    @ViewBuilder let end: End

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        SurahSign(surah: surah.id)
                        Spacer()
                        end.foregroundStyle(.secondary)
                    }
                    words
                }
            } else {
                HStack(spacing: 12) {
                    SurahSign(surah: surah.id).frame(width: 48)
                    words
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                    end
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title ?? surah.name(in: locale)).font(.body)
            detail
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List {
            if let surah = SampleApp.english.corpus.place(of: 2255)?.ayah.surah {
                SurahRow(surah: surah, detail: Text(verbatim: "286")) { EmptyView() }
            }
        }
    }
#endif
