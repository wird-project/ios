import Foundation
import SwiftData
import WirdDomain

@Model
final class CustomPractice {
    var id: UUID = UUID()
    var programID: UUID?
    var selectionJSON: String = ""
    var goalJSON: String?
    var shareJSON: String?
    var position: Int = 0
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast

    init(
        id: UUID = UUID(),
        programID: UUID,
        selection: Selection,
        goal: Goal?,
        share: Share?,
        position: Int,
        createdAt: Date
    ) throws {
        self.id = id
        self.programID = programID
        self.position = position
        self.createdAt = createdAt
        try set(selection, goal: goal, share: share)
        updatedAt = createdAt
    }

    var contentID: ContentID {
        .own(id)
    }

    func selection(logger: any StoreLogging) -> Selection? {
        logger.read(selectionJSON)
    }

    func set(_ selection: Selection, goal: Goal?, share: Share?) throws {
        (selectionJSON, goalJSON, shareJSON) = try (selection.storedJSON, goal?.storedJSON, share?.storedJSON)
        updatedAt = .now
    }

    func practice(logger: any StoreLogging) -> Practice? {
        selection(logger: logger).map {
            Practice(
                id: contentID,
                selection: $0,
                goal: logger.read(goalJSON),
                share: logger.read(shareJSON),
                proof: []
            )
        }
    }
}
