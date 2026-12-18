import Foundation
import Observation
import SwiftData
import WirdDomain

/// The reader's bookmarks, and where readings outside any Program were left.
@Observable
public final class QuranPlaceStore {
    /// Continue Reading shows the newest alone.
    static let recentPlacesKept = 1

    /// In the reader's order, a new one first.
    public private(set) var bookmarks: [Bookmark] = []
    /// The newest first.
    public private(set) var recentPlaces: [RecentPlace] = []

    @ObservationIgnored private let database: UserDatabase

    init(_ database: UserDatabase) {
        self.database = database
        database.follow(BookmarkRow.self) { [weak self] in
            guard let self else { return }
            bookmarks = try bookmarkRows().map(\.bookmark)
        }
        database.follow(RecentPlaceRow.self) { [weak self] in
            guard let self else { return }
            // An older build kept more: they wait for the next place kept to go.
            recentPlaces = try placeRows().prefix(Self.recentPlacesKept).map(\.place)
        }
    }

    /// Keeps the page this āyah begins, first among the bookmarks.
    @discardableResult
    public func addBookmark(at ayahID: Int, on instant: Date = .now) -> Bookmark {
        let first = (bookmarks.first?.position ?? 1) - 1
        let bookmark = Bookmark(ayahID: ayahID, keptAt: instant, position: first)
        database.change { database.insert(BookmarkRow(bookmark)) }
        return bookmark
    }

    /// Takes one bookmark away.
    public func removeBookmark(_ id: UUID) {
        database.change { try database.delete(bookmarkRows().filter { $0.id == id }) }
    }

    /// Puts a removed bookmark back in its place.
    public func restoreBookmark(_ bookmark: Bookmark) {
        database.change {
            let rows = try bookmarkRows()
            guard !rows.contains(where: { $0.id == bookmark.id }) else { return }
            if rows.contains(where: { $0.position == bookmark.position }) {
                for row in rows where row.position >= bookmark.position {
                    row.position += 1
                }
            }
            database.insert(BookmarkRow(bookmark))
        }
    }

    /// Puts the bookmarks in this order.
    public func reorderBookmarks(_ ids: [UUID]) {
        database.change {
            let rows = try bookmarkRows()
            let byID = Dictionary(rows.map { ($0.id, $0) }) { first, _ in first }
            for (position, id) in ProgramOrder.rearranging(ids, in: rows.map(\.id)).enumerated() {
                byID[id]?.position = position
            }
        }
    }

    /// Keeps the place a reading outside any Program was left at.
    public func keepPlace(_ place: RecentPlace) {
        database.change {
            if let row = try placeRows().first(where: { $0.id == place.id }) {
                row.take(place)
            } else {
                database.insert(RecentPlaceRow(place))
            }
            try database.delete(Array(placeRows().dropFirst(Self.recentPlacesKept)))
        }
    }

    /// Forgets every place, the older ones an earlier build kept with them.
    public func removePlaces() {
        database.change { try database.delete(placeRows()) }
    }

    private func bookmarkRows() throws -> [BookmarkRow] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position)]))
    }

    private func placeRows() throws -> [RecentPlaceRow] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.leftAt, order: .reverse)]))
    }
}
