import WirdDomain
import WirdStore

extension QuranPlaceStore {
    /// The reading already kept on this page, which opening the page again goes on with.
    func recentPlace(onPage page: Int, in corpus: Corpus) -> RecentPlace? {
        recentPlaces.first { corpus.place(of: $0.ayahID)?.page == page }
    }

    /// Two readings left on one page are one place, unless the reader marked an āyah there.
    func dropTwins(of kept: RecentPlace, in corpus: Corpus) {
        let page = corpus.place(of: kept.ayahID)?.page
        for place in recentPlaces
            where place.id != kept.id && !place.isMarked && corpus.place(of: place.ayahID)?.page == page
        {
            removePlace(place.id)
        }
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
