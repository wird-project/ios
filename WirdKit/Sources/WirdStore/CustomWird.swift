import Foundation
import SwiftData
import WirdDomain

@Model
final class CustomWird {
    var id: UUID = UUID()
    var name: String = ""
    var summary: String?
    var position: Int = 0
    var colour: String?
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast

    init(id: UUID = UUID(), name: String, summary: String?, colour: CollectionColour, position: Int, createdAt: Date) {
        self.id = id
        self.name = name
        self.summary = summary
        self.colour = colour.rawValue
        self.position = position
        self.createdAt = createdAt
        updatedAt = createdAt
    }

    var contentID: ContentID {
        .own(id)
    }

    var collection: OwnCollection {
        OwnCollection(
            id: contentID, name: name, summary: summary, position: position,
            colour: colour.flatMap(CollectionColour.init) ?? CollectionColour
                .allCases[position % CollectionColour.allCases.count]
        )
    }
}
