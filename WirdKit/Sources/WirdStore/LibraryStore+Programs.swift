import Foundation
import SwiftData
import WirdDomain

public extension LibraryStore {
    /// Makes a Program, last in its Collection. `nil` where its hours never open.
    @discardableResult
    func addProgram(
        to collectionID: ContentID,
        name: String,
        schedule: Schedule?,
        isReading: Bool = false
    ) -> ContentID? {
        guard schedule?.opensWindow != false else { return nil }
        return database.change { () -> ContentID? in
            guard let collection = try collectionRow(collectionID) else { return nil }
            let program = try CustomProgram(
                wirdID: collection.id,
                name: name,
                schedule: schedule,
                isReading: isReading,
                position: programRows(in: collection.id).map(\.position).next,
                createdAt: .now
            )
            database.insert(program)
            return program.contentID
        } ?? nil
    }

    /// Puts a Collection's Programs in this order.
    func reorderPrograms(_ ids: [ContentID], in collectionID: ContentID) {
        database.change {
            guard let collection = try collectionRow(collectionID) else { return }
            let current = try programRows(in: collection.id)
            let byID = Dictionary(current.map { ($0.id, $0) }) { first, _ in first }
            let order = ProgramOrder.rearranging(ids.compactMap(\.ownID), in: current.map(\.id))
            for (position, id) in order.enumerated() {
                byID[id]?.position = position
            }
        }
    }

    /// Deletes a Program so that it can be had back, with its place in My Wird and what was said of it. It is gone
    /// everywhere at once, and for good after `finishDeleting()`.
    func deleteForNow(_ id: ContentID) {
        database.change { try programRow(id)?.deletedAt = .now }
    }

    /// Has a deleted Program back as it was.
    func undelete(_ id: ContentID) {
        database.change { try programRow(id)?.deletedAt = nil }
    }

    /// Deletes for good what could still be had back: of one of the reader's Collections, or of all.
    func finishDeleting(in collectionID: ContentID? = nil) {
        let isLeft = collectionID.map { lastDeleted(in: $0) != nil } ?? true
        guard isLeft else { return }
        database.change {
            for program in try programRows() where program.deletedAt != nil
                && (collectionID == nil || program.wirdID == collectionID?.ownID)
            {
                try remove(program)
            }
        }
    }

    /// Deletes a Program for good, and what was said of it.
    func deleteProgram(_ id: ContentID) {
        database.change {
            guard let program = try programRow(id) else { return }
            try remove(program)
        }
    }
}

extension LibraryStore {
    /// Removes a Program's row with all that hangs from it.
    func remove(_ program: CustomProgram) throws {
        let id = program.contentID
        try database.delete(practiceRows(in: program.id))
        try database.delete(database.entryRows(of: id))
        for sitting in try database.sittingRows(of: id) {
            try database.remove(sitting)
        }
        try setPicture(nil, for: id)
        try setPhoto(nil, for: id)
        database.delete([program])
    }

    func practices(of program: CustomProgram) throws -> [Practice] {
        try practiceRows(in: program.id).compactMap { $0.practice(logger: database.logger) }
    }

    func isSound(_ program: CustomProgram, at schedule: Schedule?, holding practices: [Practice]) -> Bool {
        Program(
            id: program.contentID, position: 0, name: nil, arabicName: nil, schedule: schedule, practices: practices,
            isReading: program.isReading
        ).isSound
    }
}
