import Foundation
import WirdDomain

public extension LibraryStore {
    /// One of the reader's Programs as it stands, to be changed.
    func draft(of id: ContentID) -> ProgramDraft? {
        guard let program = ownPrograms.first(where: { $0.id == id }) else { return nil }
        var draft = ProgramDraft(changing: program, in: collectionID(of: id), isInMyWird: isInMyWird(id))
        (draft.picture, draft.photo) = (chosenPictures[id], photos[id])
        return draft
    }

    /// A copy of a Program. One of the reader's own stands beside it, with its picture. A shipped one's is kept in the
    /// reader's last Collection, and takes the original's place in My Wird where it has one.
    func draft(copying program: Program, named name: String) -> ProgramDraft {
        guard program.id.shippedID == nil else {
            return ProgramDraft(
                copying: program, named: name, in: ownCollections.last?.id, isInMyWird: isInMyWird(program.id)
            )
        }
        var draft = ProgramDraft(
            copying: program, named: program.isNamed ? name : "", in: collectionID(of: program.id), isInMyWird: false
        )
        (draft.picture, draft.photo) = (chosenPictures[program.id], photos[program.id])
        return draft
    }

    /// The reader's Collection that holds one of their Programs.
    func collectionID(of programID: ContentID) -> ContentID? {
        ownCollections.first { ownPrograms(in: $0.id).contains { $0.id == programID } }?.id
    }

    /// Keeps a Program as its draft has it, in one change: its words and times, its Practices, its picture, its
    /// Collection, and its place in My Wird. A reader with no Collection yet gets one with the name given. `nil` where
    /// the times and the Practices cannot stand together.
    @discardableResult
    func save(_ draft: ProgramDraft, firstCollectionNamed name: String) -> ContentID? {
        guard draft.program.isSound else { return nil }
        return database.change { () -> ContentID? in
            let collection = try draft.collectionID.flatMap { try collectionRow($0) } ?? collectionRows().first
                ?? insertCollection(name: name)
            let program = try programRow(draft.id) ?? insertProgram(draft, in: collection)
            if program.wirdID != collection.id {
                program.position = try programRows(in: collection.id).map(\.position).next
                program.wirdID = collection.id
            }
            program.name = draft.keptName ?? ""
            program.summary = draft.keptSummary
            try program.set(draft.schedule)
            try setPractices(draft.practices, of: program)
            if chosenPictures[draft.id] != draft.picture {
                try setPicture(draft.picture, for: draft.id)
            }
            if photos[draft.id] != draft.photo {
                try setPhoto(draft.photo, for: draft.id)
            }
            try setPlaceInMyWird(of: draft)
            return program.contentID
        } ?? nil
    }
}

private extension LibraryStore {
    func isInMyWird(_ id: ContentID) -> Bool {
        database.read(or: false) { try !database.entryRows(of: id).isEmpty }
    }

    func insertProgram(_ draft: ProgramDraft, in collection: CustomWird) throws -> CustomProgram {
        let program = try CustomProgram(
            id: draft.id.ownID ?? UUID(),
            wirdID: collection.id,
            name: "",
            schedule: draft.schedule,
            sourceProgramID: draft.sourceID?.shippedID,
            isReading: draft.isReading,
            position: programRows(in: collection.id).map(\.position).next,
            createdAt: .now
        )
        database.insert(program)
        return program
    }

    /// A Practice that cannot be read was never in the draft: it stays, in its place.
    func setPractices(_ practices: [Practice], of program: CustomProgram) throws {
        var rows = try practiceRows(in: program.id)
        let ids = practices.compactMap(\.id.ownID)
        let gone = rows.filter { !ids.contains($0.id) && $0.practice(logger: database.logger) != nil }
        database.delete(gone)
        rows.removeAll { row in gone.contains { $0.id == row.id } }
        for practice in practices {
            if let row = rows.first(where: { $0.id == practice.id.ownID }) {
                if row.practice(logger: database.logger) != practice {
                    try row.set(practice.selection, goal: practice.goal, share: practice.share)
                }
            } else if let id = practice.id.ownID {
                let row = try CustomPractice(
                    id: id, programID: program.id, selection: practice.selection, goal: practice.goal,
                    share: practice.share, position: rows.map(\.position).next, createdAt: .now
                )
                database.insert(row)
                rows.append(row)
            }
        }
        let byID = Dictionary(rows.map { ($0.id, $0) }) { first, _ in first }
        for (position, id) in ProgramOrder.rearranging(ids, in: rows.map(\.id)).enumerated() {
            if let row = byID[id], row.position != position {
                row.position = position
            }
        }
    }

    /// A copy takes the entry of the shipped Program it was made from, with its hours and reminder. One that was not
    /// there starts with its reminder on. A Program with no set time has neither.
    func setPlaceInMyWird(of draft: ProgramDraft) throws {
        let entries = try database.entryRows(of: draft.programInMyWird)
        guard draft.isInMyWird else { return database.delete(entries) }
        if entries.isEmpty {
            let position = try database.entryRows().map(\.position).next
            let reminder = draft.schedule?.opensWindow == true ? Reminder(first: 0) : nil
            try database.insert(EntryRow(Entry(programID: draft.id, position: position, reminder: reminder)))
        }
        for entry in entries {
            entry.programCode = draft.id.identifierToken
            if draft.schedule == nil {
                try entry.set(time: nil, reminder: nil)
            }
        }
    }
}
