import Foundation
import SwiftData
import WirdDomain

@Model
final class RecitationRow {
    #Index<RecitationRow>([\.id], [\.programCode, \.begunAt], [\.lastOpenedAt])

    var id: UUID = UUID()
    var programCode: String = ""
    var entryID: UUID?
    var openedAt: Date = Date.distantPast
    var day: Date?
    var periodStart: Date = Date.distantPast
    var periodEnd: Date = Date.distantPast
    var begunAt: Date = Date.distantPast
    var endedAt: Date?
    var isCarriedOver: Bool = false
    var portionJSON: String = ""
    /// When it was opened last, and never before its own opening: a reading in shares is opened again and again in its
    /// period. History is read by it. Builds up to 8 did not keep it, and `SittingStore` fills it.
    var lastOpenedAt: Date = Date.distantPast

    init(_ sitting: Sitting) throws {
        id = sitting.id
        programCode = sitting.programID.identifierToken
        entryID = sitting.entryID
        openedAt = sitting.openedAt
        day = sitting.day
        periodStart = sitting.periodStart
        periodEnd = sitting.periodEnd
        begunAt = sitting.begunAt
        endedAt = sitting.endedAt
        isCarriedOver = sitting.isCarriedOver
        portionJSON = try sitting.portion.storedJSON
        lastOpenedAt = sitting.lastOpenedAt
    }

    func sitting(progress: [PracticeProgressRow], logger: any StoreLogging) -> Sitting? {
        logger.readID(programCode).map {
            Sitting(
                id: id,
                programID: $0,
                entryID: entryID,
                openedAt: openedAt,
                day: day,
                periodStart: periodStart,
                periodEnd: periodEnd,
                begunAt: begunAt,
                endedAt: endedAt,
                isCarriedOver: isCarriedOver,
                portion: logger.read(portionJSON) ?? [],
                progress: Dictionary(
                    progress.compactMap { row in
                        logger.readID(row.practiceIDCode).map { ($0, row.progress(logger: logger)) }
                    },
                    uniquingKeysWith: { _, latest in latest }
                )
            )
        }
    }
}

@Model
final class PracticeProgressRow {
    #Index<PracticeProgressRow>([\.recitationID])

    var id: UUID = UUID()
    var recitationID: UUID = UUID()
    var practiceIDCode: String = ""
    var count: Int = 0
    var isCompleted: Bool = false
    var placeAyahID: Int?
    var openingsJSON: String?

    init(recitationID: UUID, practiceID: ContentID, progress: PracticeProgress) throws {
        self.recitationID = recitationID
        practiceIDCode = practiceID.identifierToken
        try apply(progress)
    }

    /// Openings that cannot be read are never written over.
    func apply(_ progress: PracticeProgress) throws {
        count = progress.count
        isCompleted = progress.isCompleted
        placeAyahID = progress.place
        if openingsJSON.map({ (try? [PracticeProgress.Opening](storedJSON: $0)) != nil }) ?? true {
            openingsJSON = try progress.openings.isEmpty ? nil : progress.openings.storedJSON
        }
    }

    func progress(logger: any StoreLogging) -> PracticeProgress {
        PracticeProgress(
            count: count,
            isCompleted: isCompleted,
            place: placeAyahID,
            openings: logger.read(openingsJSON) ?? []
        )
    }
}
