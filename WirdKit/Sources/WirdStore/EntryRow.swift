import Foundation
import SwiftData
import WirdDomain

@Model
final class EntryRow {
    var id: UUID = UUID()
    var programCode: String = ""
    var position: Int = 0
    var timeJSON: String?
    var reminderJSON: String?
    var isShareOpened: Bool = false

    init(_ entry: Entry) throws {
        id = entry.id
        programCode = entry.programID.identifierToken
        position = entry.position
        isShareOpened = entry.isShareOpened
        try set(time: entry.time, reminder: entry.reminder)
    }

    func set(time: DailyWindow?, reminder: Reminder?) throws {
        (timeJSON, reminderJSON) = try (time?.storedJSON, reminder?.storedJSON)
    }

    func entry(logger: any StoreLogging) -> Entry? {
        logger.readID(programCode).map {
            Entry(
                id: id,
                programID: $0,
                position: position,
                time: logger.read(timeJSON),
                reminder: logger.read(reminderJSON),
                isShareOpened: isShareOpened
            )
        }
    }
}
