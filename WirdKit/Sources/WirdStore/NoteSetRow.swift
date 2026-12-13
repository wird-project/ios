import Foundation
import SwiftData
import WirdDomain

@Model
final class NoteSetRow {
    var id: UUID = UUID()
    var name: String = ""
    var position: Int = 0
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast

    init(id: UUID = UUID(), name: String, position: Int, createdAt: Date) {
        self.id = id
        self.name = name
        self.position = position
        self.createdAt = createdAt
        updatedAt = createdAt
    }

    var noteSet: NoteSet {
        NoteSet(id: id, name: name, position: position)
    }
}
