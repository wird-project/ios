import Foundation
import SwiftData
import WirdDomain

@Model
final class RecentPlaceRow {
    var id: UUID = UUID()
    var ayahID: Int = 0
    var isMarked: Bool = false
    var leftAt: Date = Date.distantPast

    init(_ place: RecentPlace) {
        id = place.id
        take(place)
    }

    func take(_ place: RecentPlace) {
        ayahID = place.ayahID
        isMarked = place.isMarked
        leftAt = place.leftAt
    }

    var place: RecentPlace {
        RecentPlace(id: id, ayahID: ayahID, isMarked: isMarked, leftAt: leftAt)
    }
}
