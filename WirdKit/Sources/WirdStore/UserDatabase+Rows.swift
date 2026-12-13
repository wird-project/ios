import Foundation
import SwiftData
import WirdDomain

/// The rows more than one store reads or removes.
extension UserDatabase {
    func entryRows() throws -> [EntryRow] {
        try fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position)]))
    }

    func entryRows(of programID: ContentID) throws -> [EntryRow] {
        let code = programID.identifierToken
        return try entryRows().filter { $0.programCode == code }
    }

    func practiceRows() throws -> [CustomPractice] {
        try fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position), SortDescriptor(\.createdAt)]))
    }

    func progressRows(of sittingID: UUID) throws -> [PracticeProgressRow] {
        try fetch(FetchDescriptor(predicate: #Predicate { $0.recitationID == sittingID }))
    }

    func sittingRows(of programID: ContentID) throws -> [RecitationRow] {
        let code = programID.identifierToken
        return try fetch(FetchDescriptor(predicate: #Predicate { $0.programCode == code }))
    }

    func remove(_ sitting: RecitationRow) throws {
        try delete(progressRows(of: sitting.id))
        delete([sitting])
    }
}

extension [Int] {
    /// The position after the last one. Deleting leaves gaps, so a count of the rows is not it.
    var next: Int {
        (self.max() ?? -1) + 1
    }
}
