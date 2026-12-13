import SwiftUI
import WirdDomain
import WirdStore

/// Every āyah kept, in the reader's own order.
struct BookmarksView: View {
    struct Route: Hashable {}

    let open: (MushafPlace) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    @State private var isEditing = false
    @State private var removed: [Bookmark] = []
    @AccessibilityFocusState private var focus: UUID?

    private var isLarge: Bool { textSize.isAccessibilitySize }
    private var editMode: EditMode { isEditing && !isLarge ? .active : .inactive }

    var body: some View {
        List {
            ForEach(places.bookmarks) { row($0) }
                .onMove { move(from: $0, to: $1) }
                .moveDisabled(!isEditing)
                .listRowBackground(Color(.secondarySystemBackground))
                .listRowInsets(.vertical, 8)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        .environment(\.editMode, .constant(editMode))
        .overlay {
            if places.bookmarks.isEmpty {
                NoBookmarks()
            }
        }
        .navigationTitle("Bookmarks")
        .toolbar { bar }
        .onDisappear { removed = [] }
    }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        if !removed.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Button("Undo", systemImage: "arrow.uturn.backward", action: undo)
            }
            ToolbarSpacer(.fixed, placement: .primaryAction)
        }
        if !places.bookmarks.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Button(isEditing ? "Done" : "Edit") { withAnimation { isEditing.toggle() } }
            }
        }
    }

    // MARK: - A row

    @ViewBuilder private func row(_ bookmark: Bookmark) -> some View {
        if let place = corpus.place(of: bookmark.ayahID) {
            if isEditing {
                editedRow(bookmark, place)
            } else {
                Button { open(place) } label: {
                    AyahRow(place: place) {
                        Text(verbatim: bookmark.keptAt.day(in: locale))
                    }
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Remove Bookmark", systemImage: "bookmark.slash") { remove(bookmark) }
                }
            }
        }
    }

    private func editedRow(_ bookmark: Bookmark, _ place: MushafPlace) -> some View {
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 4))
        return layout {
            if !isLarge {
                minus(bookmark, place).padding(.leading, -8)
            }
            AyahRow(place: place) {}
                .accessibilityFocused($focus, equals: bookmark.id)
                .accessibilitySortPriority(1)
                .accessibilityActions {
                    if isLarge {
                        moves(of: bookmark)
                    }
                }
            if isLarge {
                HStack {
                    minus(bookmark, place)
                    Spacer()
                    Image(systemName: "line.3.horizontal")
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func minus(_ bookmark: Bookmark, _ place: MushafPlace) -> some View {
        MinusButton(name: place.ayah.surah.name(in: locale)) { remove(bookmark) }
    }

    @ViewBuilder private func moves(of bookmark: Bookmark) -> some View {
        if let place = places.bookmarks.firstIndex(of: bookmark) {
            if place < places.bookmarks.count - 1 {
                Button("Move Down") { move(from: [place], to: place + 2) }
            }
            if place > 0 {
                Button("Move Up") { move(from: [place], to: place - 1) }
            }
        }
    }

    // MARK: - What it changes

    private func remove(_ bookmark: Bookmark) {
        let left = places.bookmarks
        let next = left.drop { $0.id != bookmark.id }.dropFirst().first ?? left.last { $0.id != bookmark.id }
        withAnimation {
            places.removeBookmark(bookmark.id)
            removed.append(bookmark)
            if places.bookmarks.isEmpty {
                isEditing = false
            }
        }
        focus = next?.id
    }

    private func undo() {
        guard let last = removed.popLast() else { return }
        withAnimation { places.restoreBookmark(last) }
        focus = last.id
    }

    private func move(from rows: IndexSet, to row: Int) {
        var ids = places.bookmarks.map(\.id)
        ids.move(fromOffsets: rows, toOffset: row)
        withAnimation { places.reorderBookmarks(ids) }
    }
}

#if DEBUG
    #Preview("Kept") {
        NavigationStack { BookmarksView { _ in } }.models(.withBookmarks())
    }

    #Preview("None") {
        NavigationStack { BookmarksView { _ in } }.models(.bundledPreview(language: .english))
    }
#endif
