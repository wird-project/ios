import Foundation
import SwiftData
import WirdDomain

public extension LibraryStore {
    /// Puts a Practice last in a Program of the reader's. `nil` where the two cannot stand together.
    @discardableResult
    func addPractice(
        to programID: ContentID, selection: Selection, goal: Goal?, share: Share? = nil
    ) -> ContentID? {
        database.change { () -> ContentID? in
            guard let program = try programRow(programID) else { return nil }
            let id = UUID()
            let added = Practice(id: .own(id), selection: selection, goal: goal, share: share, proof: [])
            let held = try practices(of: program)
            guard isSound(program, at: program.schedule(logger: database.logger), holding: held + [added]) else {
                return nil
            }
            try database.insert(CustomPractice(
                id: id,
                programID: program.id,
                selection: selection,
                goal: goal,
                share: share,
                position: practiceRows(in: program.id).map(\.position).next,
                createdAt: .now
            ))
            return added.id
        } ?? nil
    }
}

extension LibraryStore {
    /// Counts a Practice to another number. A share is read and never counted.
    func setGoal(_ goal: Goal, of id: ContentID) throws {
        guard let uuid = id.ownID else { return }
        let found = FetchDescriptor(predicate: #Predicate<CustomPractice> { $0.id == uuid })
        guard let row = try database.fetch(found).first,
              let practice = row.practice(logger: database.logger), practice.share == nil
        else { return }
        try row.set(practice.selection, goal: goal, share: nil)
    }

    func practiceRows(in programID: UUID) throws -> [CustomPractice] {
        try database.practiceRows().filter { $0.programID == programID }
    }
}
