import WirdDomain
import WirdStore

extension QuranPlaceStore {
    /// The reading already kept on this page, which opening the page again goes on with.
    func recentPlace(onPage page: Int, in corpus: Corpus) -> RecentPlace? {
        recentPlaces.first { corpus.place(of: $0.ayahID)?.page == page }
    }

    /// Keeps a bookmark on an āyah, or takes away every one it has.
    func bookmark(_ ayahID: Int, _ isKept: Bool) {
        if isKept {
            addBookmark(at: ayahID)
        } else {
            bookmarks.filter { $0.ayahID == ayahID }.map(\.id).forEach(removeBookmark)
        }
    }
}
