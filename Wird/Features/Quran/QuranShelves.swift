import SwiftUI
import WirdDomain
import WirdStore

/// Continue Reading and the Bookmarks, each a shelf of its newest.
struct QuranShelves: View {
    let open: (MushafPlace, RecentPlace?) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private static let most = 10

    var body: some View {
        if !places.recentPlaces.isEmpty {
            shelf { heading("Continue Reading") } tiles: {
                ForEach(places.recentPlaces.prefix(Self.most), content: tile)
            }
        }
        if !places.bookmarks.isEmpty {
            shelf { bookmarksHeading } tiles: {
                ForEach(places.bookmarks.prefix(Self.most), content: tile)
            }
        }
    }

    private func shelf(
        @ViewBuilder heading: () -> some View, @ViewBuilder tiles: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            heading()
            let row = HStack(alignment: .top, spacing: 10, content: tiles)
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

    private func heading(_ words: LocalizedStringKey) -> some View {
        Text(words)
            .font(.title2.bold())
            .foregroundStyle(Color.primary)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, 16)
    }

    private var bookmarksHeading: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        let all = LocalizedStringKey("All \(Numerals.string(places.bookmarks.count, in: locale))")
        return layout {
            heading("Bookmarks").frame(maxWidth: .infinity, alignment: .leading)
            NavigationLink(value: BookmarksView.Route()) {
                Text(all).font(.body)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text("\(Text(all)), \(Text("Bookmarks"))"))
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder private func tile(_ recent: RecentPlace) -> some View {
        if let place = corpus.place(of: recent.ayahID) {
            let surah = place.ayah.surah.name(in: locale)
            let isJustLeft = recent.leftAt.timeIntervalSinceNow > -60
            let left = (isJustLeft ? .now : recent.leftAt).formatted(.relative(presentation: .named).locale(locale))
            tile(
                place,
                name: recent.isMarked ? "\(surah) \(place.ayah.ayahInSurah.written(in: locale))" : surah,
                detail: Text(dotted: "Page \(place.page.written(in: locale)) · \(left)")
            ) {
                open(place, recent)
            }
            .contextMenu {
                Button("Remove from Continue Reading", systemImage: "minus.circle") {
                    withAnimation { places.removePlace(recent.id) }
                }
            }
        }
    }

    @ViewBuilder private func tile(_ bookmark: Bookmark) -> some View {
        if let place = corpus.place(of: bookmark.ayahID) {
            tile(
                place,
                name: place.ayah.surah.name(in: locale),
                detail: Text(dotted: "Page \(place.page.written(in: locale)) · Juzʾ \(place.juz.written(in: locale))")
            ) {
                open(place, nil)
            }
            .contextMenu {
                Button("Remove Bookmark", systemImage: "bookmark.slash") {
                    withAnimation { places.removeBookmark(bookmark.id) }
                }
            }
        }
    }

    private func tile(_ place: MushafPlace, name: String, detail: Text, open: @escaping () -> Void) -> some View {
        Button(action: open) {
            HStack(spacing: 12) {
                if !textSize.isAccessibilitySize {
                    SurahSign(surah: place.ayah.surah.id).frame(width: 48)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name).font(.headline)
                    detail
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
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
