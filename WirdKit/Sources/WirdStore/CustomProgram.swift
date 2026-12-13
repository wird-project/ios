import Foundation
import SwiftData
import WirdDomain

@Model
final class CustomProgram {
    var id: UUID = UUID()
    var wirdID: UUID?
    var name: String = ""
    var summary: String?
    var position: Int = 0
    var scheduleJSON: String = ""
    var sourceProgramID: Int?
    var isReading: Bool = false
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast
    /// Since when it is deleted but can be had back. `nil` while it is the reader's.
    var deletedAt: Date?

    init(
        id: UUID = UUID(),
        wirdID: UUID,
        name: String,
        summary: String? = nil,
        schedule: Schedule?,
        sourceProgramID: Int? = nil,
        isReading: Bool = false,
        position: Int,
        createdAt: Date
    ) throws {
        self.id = id
        self.wirdID = wirdID
        self.name = name
        self.summary = summary
        self.position = position
        scheduleJSON = try Self.stored(schedule)
        self.sourceProgramID = sourceProgramID
        self.isReading = isReading
        self.createdAt = createdAt
        updatedAt = createdAt
    }

    var contentID: ContentID {
        .own(id)
    }

    /// `nil` for a Program with no set time, and where the schedule cannot be read.
    func schedule(logger: any StoreLogging) -> Schedule? {
        isUntimed ? nil : logger.read(scheduleJSON)
    }

    func set(_ schedule: Schedule?) throws {
        scheduleJSON = try Self.stored(schedule)
        updatedAt = .now
    }

    var isUntimed: Bool {
        scheduleJSON == Self.noSchedule
    }

    private static let noSchedule = "null"

    private static func stored(_ schedule: Schedule?) throws -> String {
        try schedule?.storedJSON ?? noSchedule
    }

    func program(practices: [Practice], logger: any StoreLogging) -> Program? {
        let schedule = schedule(logger: logger)
        guard schedule != nil || isUntimed else { return nil }
        return Program(
            id: contentID,
            position: position,
            name: name.isEmpty ? nil : name,
            arabicName: nil,
            summary: summary,
            sourceID: sourceProgramID.map(ContentID.shipped),
            schedule: schedule,
            practices: practices,
            isReading: isReading
        )
    }
}
