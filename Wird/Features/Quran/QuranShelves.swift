import SwiftUI
import WirdDomain
import WirdStore

/// Bookmarks: one row, Continue Reading first, then the newest āyāt kept.
struct QuranShelves: View {
    let open: (MushafPlace, RecentPlace?) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private static let most = 10

    var body: some View {
        let recent = places.recentPlaces.first
        if recent != nil || !places.bookmarks.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                heading
                let row = HStack(alignment: .top, spacing: 10) {
                    if let recent {
                        tile(recent)
                    }
                    ForEach(places.bookmarks.prefix(Self.most), content: tile)
                }
                ViewThatFits(in: .horizontal) {
                    row.padding(.horizontal, 16)
                    ScrollView(.horizontal) {
                        row.scrollTargetLayout()
                    }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                    .scrollIndicators(.hidden)
                }
            }
        }
    }

    private var heading: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        let all = LocalizedStringKey("All \(Numerals.string(places.bookmarks.count, in: locale))")
        return layout {
            Text("Bookmarks")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            if !places.bookmarks.isEmpty {
                NavigationLink(value: BookmarksView.Route()) {
                    Text(all).font(.body)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text("\(Text(all)), \(Text("Bookmarks"))"))
            }
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder private func tile(_ recent: RecentPlace) -> some View {
        if let place = corpus.place(of: recent.ayahID) {
            let menu = Button("Remove from Continue Reading", systemImage: "minus.circle") {
                withAnimation { places.removePlaces() }
            }
            tile(
                place,
                title: Text("Continue Reading"),
                detail: Text(dotted: "\(ayah(of: place)) · Page \(place.page.written(in: locale))")
            ) {
                open(place, recent)
            }
            .contextMenu { menu }
            .accessibilityActions { menu }
        }
    }

    @ViewBuilder private func tile(_ bookmark: Bookmark) -> some View {
        if let place = corpus.place(of: bookmark.ayahID) {
            let menu = Button("Remove Bookmark", systemImage: "bookmark.slash") {
                withAnimation { places.removeBookmark(bookmark.id) }
            }
            tile(
                place,
                title: Text(verbatim: ayah(of: place)),
                detail: Text(dotted: "Page \(place.page.written(in: locale)) · Juzʾ \(place.juz.written(in: locale))")
            ) {
                open(place, nil)
            }
            .contextMenu { menu }
            .accessibilityActions { menu }
        }
    }

    /// The sūrah's name and the āyah's number in it: «Al-Baqarah 255».
    private func ayah(of place: MushafPlace) -> String {
        "\(place.ayah.surah.name(in: locale)) \(place.ayah.ayahInSurah.written(in: locale))"
    }

    private func tile(_ place: MushafPlace, title: Text, detail: Text, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 4) {
                if !textSize.isAccessibilitySize {
                    SurahSign(surah: place.ayah.surah.id).frame(width: 48)
                }
                VStack(alignment: .leading, spacing: 0) {
                    title.font(.subheadline.weight(.semibold))
                    detail
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 8)
            .padding(.trailing, 16)
            .padding(.vertical, 8)
            .frame(width: textSize.isAccessibilitySize ? 330 : 250)
            .frame(minHeight: 58)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: Corner.card))
            .contentShape([.interaction, .contextMenuPreview], .rect(cornerRadius: Corner.card))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
