import Foundation
import SwiftData
import WirdDomain

@Model
final class NoteRow {
    var id: UUID = UUID()
    var setID: UUID?
    var title: String = ""
    var body: String = ""
    var position: Int = 0
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast

    init(id: UUID = UUID(), setID: UUID, title: String, body: String, position: Int, createdAt: Date) {
        self.id = id
        self.setID = setID
        self.title = title
        self.body = body
        self.position = position
        self.createdAt = createdAt
        updatedAt = createdAt
    }

    var note: NoteText {
        NoteText(id: id, title: title, body: body)
    }
}
