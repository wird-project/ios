import SwiftUI
import WirdDomain
import WirdStore

/// Every place in the muṣḥaf one touch away, opened at the reader's own.
struct MushafContents: View {
    let here: MushafPlace
    let choose: (MushafPlace) -> Void

    private enum Shelf {
        case surahs, juz, bookmarks
    }

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var shelf = Shelf.surahs

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 20) {
                        switch shelf {
                        case .surahs: MushafSections(list: .surahs, here: here, open: open)
                        case .juz: MushafSections(list: .juz, here: here, open: open)
                        case .bookmarks: bookmarks
                        }
                    }
                    .padding(.vertical, 12)
                }
                .id(shelf)
                .task(id: shelf) { await find(with: scroll) }
            }
            .overlay {
                if shelf == .bookmarks, places.bookmarks.isEmpty {
                    NoBookmarks()
                }
            }
            .safeAreaBar(edge: .top) {
                Picker("Contents", selection: $shelf) {
                    Text("Sūrahs").tag(Shelf.surahs)
                    Text("Juzʾ").tag(Shelf.juz)
                    Text("Bookmarks").tag(Shelf.bookmarks)
                }
                .pickerStyle(.segmented)
                .controlSize(.large)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .navigationTitle("Contents")
            .navigationSubtitle(
                Text("\(here.ayah.surah.name(in: locale)) · Page \(Numerals.string(here.page, in: locale))")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationBackground(Color(.systemBackground))
    }

    @ViewBuilder private var bookmarks: some View {
        if !places.bookmarks.isEmpty {
            RowsBox(wordsStart: 76) {
                ForEach(places.bookmarks) { bookmark in
                    if let place = corpus.place(of: bookmark.ayahID) {
                        PlaceButton(place: place) { open(place) } label: {
                            AyahRow(place: place) {}
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func open(_ place: MushafPlace) {
        choose(place)
        dismiss()
    }

    /// How long the rows of a juzʾ scrolled to take to be made.
    private static let rowsAreMade = Duration.milliseconds(50)

    /// The juzʾ first: its rows are made only once it is near the screen, and only then can one be scrolled to.
    private func find(with scroll: ScrollViewProxy) async {
        let juz: Int?, row: Int?
        switch shelf {
        case .surahs:
            juz = corpus.parts.surahs.first { $0.id == here.ayah.surah.id }?.start.juz
            row = here.ayah.surah.id
        case .juz:
            juz = here.juz
            row = corpus.parts.quarters(inJuz: here.juz).last { $0.start.id <= here.id }?.id
        case .bookmarks: return
        }
        guard let juz, let row else { return }
        scroll.scrollTo(juz, anchor: .top)
        try? await Task.sleep(for: Self.rowsAreMade)
        scroll.scrollTo(MushafSections.RowID(number: row), anchor: .center)
    }
}

#if DEBUG
    #Preview {
        let models = AppModels.withBookmarks()
        if let place = models.corpus.place(of: 2255) {
            MushafContents(here: place) { _ in }.models(models)
        }
    }
#endif
