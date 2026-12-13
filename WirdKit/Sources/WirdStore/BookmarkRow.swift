import Foundation
import SwiftData
import WirdDomain

@Model
final class BookmarkRow {
    var id: UUID = UUID()
    var ayahID: Int = 0
    var keptAt: Date = Date.distantPast
    var position: Int = 0

    init(_ bookmark: Bookmark) {
        id = bookmark.id
        ayahID = bookmark.ayahID
        keptAt = bookmark.keptAt
        position = bookmark.position
    }

    var bookmark: Bookmark {
        Bookmark(id: id, ayahID: ayahID, keptAt: keptAt, position: position)
    }
}
