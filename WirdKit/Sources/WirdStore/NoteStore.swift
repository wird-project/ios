import Foundation
import Observation
import SwiftData
import WirdDomain

/// The reader's Notes and the Sets that hold them.
@Observable
public final class NoteStore {
    /// In the reader's order.
    public private(set) var sets: [NoteSet] = []
    private var notesBySet: [UUID?: [NoteText]] = [:]

    @ObservationIgnored private let database: UserDatabase

    init(_ database: UserDatabase) {
        self.database = database
        database.follow(NoteSetRow.self, NoteRow.self) { [weak self] in
            try self?.read()
        }
    }

    private func read() throws {
        sets = try setRows().map(\.noteSet)
        notesBySet = try Dictionary(grouping: noteRows(), by: \.setID).mapValues { $0.map(\.note) }
    }

    /// One Set's Notes, in their order.
    public func notes(in setID: UUID) -> [NoteText] {
        notesBySet[setID] ?? []
    }

    /// Every Note, Set by Set.
    public var all: [NoteText] {
        sets.flatMap { notes(in: $0.id) }
    }

    /// The Set a Note is in.
    public func set(holding noteID: UUID?) -> NoteSet? {
        sets.first { notes(in: $0.id).contains { $0.id == noteID } }
    }

    // MARK: - Sets

    /// Makes a Set, last among the others.
    @discardableResult
    public func createSet(name: String) -> UUID {
        let id = UUID()
        database.change {
            try database.insert(NoteSetRow(
                id: id, name: name, position: setRows().map(\.position).next, createdAt: .now
            ))
        }
        return id
    }

    /// Gives a Set another name.
    public func renameSet(_ id: UUID, name: String) {
        database.change {
            guard let set = try setRow(id) else { return }
            set.name = name
            set.updatedAt = .now
        }
    }

    /// Puts the Sets and their Notes in this order. A Note can change its Set.
    public func arrange(_ layout: [(set: UUID, notes: [UUID])]) {
        database.change {
            for (setPosition, entry) in layout.enumerated() {
                guard let set = try setRow(entry.set) else { continue }
                set.position = setPosition
                for (position, id) in entry.notes.enumerated() {
                    guard let note = try noteRow(id) else { continue }
                    note.setID = set.id
                    note.position = position
                }
            }
        }
    }

    /// Deletes a Set with its Notes, and the Practices that read them.
    public func deleteSet(_ id: UUID) {
        database.change {
            guard let set = try setRow(id) else { return }
            let notes = try noteRows(in: set.id)
            try database.delete(practiceRows(reading: Set(notes.map(\.id))))
            database.delete(notes)
            database.delete([set])
        }
    }

    /// What deleting a Set would take with it.
    public func deletionReach(ofSet id: UUID) -> NoteSetReach {
        let noteIDs = Set(notes(in: id).map(\.id))
        let practices = database.read(or: []) { try practiceRows(reading: noteIDs) }
        return NoteSetReach(notes: noteIDs.count, practices: practices.count)
    }

    // MARK: - Notes

    /// Makes a Note, first in its Set.
    @discardableResult
    public func create(in setID: UUID, title: String, body: String) -> UUID? {
        database.change { () -> UUID? in
            guard let set = try setRow(setID) else { return nil }
            let id = UUID()
            try database.insert(NoteRow(
                id: id, setID: set.id, title: title, body: body, position: topPosition(in: set.id), createdAt: .now
            ))
            return id
        } ?? nil
    }

    /// Makes a Note in this Set, or in the reader's first, made under a name where they have none.
    @discardableResult
    public func create(in setID: UUID?, title: String, body: String, firstSetNamed name: String) -> UUID? {
        create(in: setID ?? sets.first?.id ?? createSet(name: name), title: title, body: body)
    }

    /// Keeps a Note's new words.
    public func update(_ id: UUID, title: String, body: String) {
        database.change {
            guard let note = try noteRow(id) else { return }
            note.title = title
            note.body = body
            note.updatedAt = .now
        }
    }

    /// Puts a Note first in another Set.
    public func move(_ id: UUID, toSet setID: UUID) {
        database.change {
            guard let note = try noteRow(id), note.setID != setID, let set = try setRow(setID) else { return }
            note.position = try topPosition(in: set.id)
            note.setID = set.id
            note.updatedAt = .now
        }
    }

    /// Deletes a Note, with the Practices that read it.
    public func delete(_ id: UUID) {
        database.change {
            guard let note = try noteRow(id) else { return }
            try database.delete(practiceRows(reading: [id]))
            database.delete([note])
        }
    }

    // MARK: - Rows

    private func setRow(_ id: UUID) throws -> NoteSetRow? {
        try database.fetch(FetchDescriptor(predicate: #Predicate<NoteSetRow> { $0.id == id })).first
    }

    private func setRows() throws -> [NoteSetRow] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position), SortDescriptor(\.createdAt)]))
    }

    private func topPosition(in setID: UUID) throws -> Int {
        (try noteRows(in: setID).first?.position ?? 1) - 1
    }

    private func noteRow(_ id: UUID) throws -> NoteRow? {
        try database.fetch(FetchDescriptor(predicate: #Predicate<NoteRow> { $0.id == id })).first
    }

    private func noteRows() throws -> [NoteRow] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position), SortDescriptor(\.createdAt)]))
    }

    private func noteRows(in setID: UUID) throws -> [NoteRow] {
        try noteRows().filter { $0.setID == setID }
    }

    private func practiceRows(reading noteIDs: Set<UUID>) throws -> [CustomPractice] {
        try database.practiceRows().filter { row in
            guard case let .note(read)? = row.selection(logger: database.logger) else { return false }
            return noteIDs.contains(read)
        }
    }
}

extension NoteStore: NotesReading {
    /// One Note, or `nil` once it is gone.
    public func note(id: UUID) -> NoteText? {
        notesBySet.values.lazy.flatMap(\.self).first { $0.id == id }
    }
}
