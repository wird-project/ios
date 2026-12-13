import Foundation
import Observation
import SwiftData
import WirdDomain

/// What is in My Wird, in the reader's order, with each Program's hours and reminder.
@Observable
public final class MyWirdStore {
    /// Every entry kept.
    public private(set) var entries: [Entry] = []
    /// What was taken out and can still be had back, the last one last.
    private var removed: [Entry] = []
    /// The entry Undo put back last, until its row has shown itself.
    public var broughtBack: UUID?

    @ObservationIgnored private let database: UserDatabase
    @ObservationIgnored private let library: LibraryStore

    init(_ database: UserDatabase, library: LibraryStore) {
        self.database = database
        self.library = library
        database.follow(EntryRow.self) { [weak self] in
            guard let self else { return }
            entries = try self.database.entryRows().compactMap { $0.entry(logger: self.database.logger) }
        }
    }

    /// The entries with their Programs. One whose Program is not there is left out.
    public var programs: [MyWirdEntry] {
        let known = Dictionary(library.programs.map { ($0.id, $0) }) { first, _ in first }
        return entries.compactMap { entry in
            known[entry.programID].map { MyWirdEntry(entry: entry, program: $0) }
        }
    }

    /// Puts a Program last in My Wird, or back as it was where it was only just taken out.
    @discardableResult
    public func add(_ programID: ContentID, reminder: Reminder? = nil) -> Entry {
        if let entry = removed.last(where: { $0.programID == programID }) {
            restore(entry)
            return entry
        }
        let entry = Entry(programID: programID, position: entries.map(\.position).next, reminder: reminder)
        database.change { try database.insert(EntryRow(entry)) }
        return entry
    }

    /// Takes an entry out of My Wird, to be had back until `forgetRemoved`. What was said stays in History.
    public func remove(_ id: UUID) {
        removed += entries.filter { $0.id == id }
        database.change { try database.delete(database.entryRows().filter { $0.id == id }) }
    }

    /// Whether something taken out can be had back.
    public var canUndoRemoval: Bool { !removed.isEmpty }

    /// Puts back what was taken out last.
    public func undoRemoval() {
        guard let last = removed.last else { return }
        broughtBack = last.id
        restore(last)
    }

    /// The page it was taken out on is left.
    public func forgetRemoved() {
        removed = []
        broughtBack = nil
    }

    /// Puts an entry back as it was: its place, its hours and its reminder.
    private func restore(_ entry: Entry) {
        removed.removeAll { $0.id == entry.id }
        database.change {
            let rows = try database.entryRows()
            guard !rows.contains(where: { $0.id == entry.id }) else { return }
            if rows.contains(where: { $0.position == entry.position }) {
                for row in rows where row.position >= entry.position {
                    row.position += 1
                }
            }
            try database.insert(EntryRow(entry))
        }
    }

    /// Leaves My Wird with these entries, in this order, with their hours and reminders. An entry whose Program is not
    /// there is not shown, so it stays.
    public func keep(_ kept: [MyWirdEntry]) {
        let shown = Set(programs.map(\.id))
        database.change {
            let ids = kept.map(\.id)
            let rows = try database.entryRows()
            database.delete(rows.filter { shown.contains($0.id) && !ids.contains($0.id) })
            try reorder(ids, among: rows.filter { !shown.contains($0.id) || ids.contains($0.id) })
            try setTimeAndReminder(of: kept)
        }
    }

    /// Keeps the reader's own hours and reminder, or that there are none. A Program with no set time takes neither.
    public func keepTimeAndReminder(of kept: [MyWirdEntry]) {
        database.change { try setTimeAndReminder(of: kept) }
    }

    /// Keeps that the share of a reading was opened and nothing of it is read yet, or no longer.
    public func keepShareOpened(_ isOpened: Bool, of programID: ContentID) {
        guard entries.contains(where: { $0.programID == programID && $0.isShareOpened != isOpened }) else { return }
        database.change {
            for row in try database.entryRows(of: programID) {
                row.isShareOpened = isOpened
            }
        }
    }

    /// Puts My Wird's entries in this order.
    public func reorder(_ ids: [UUID]) {
        database.change { try reorder(ids, among: database.entryRows()) }
    }

    private func reorder(_ ids: [UUID], among rows: [EntryRow]) throws {
        let byID = Dictionary(rows.map { ($0.id, $0) }) { first, _ in first }
        for (position, id) in ProgramOrder.rearranging(ids, in: rows.map(\.id)).enumerated() {
            byID[id]?.position = position
        }
    }

    private func setTimeAndReminder(of kept: [MyWirdEntry]) throws {
        let rows = try Dictionary(database.entryRows().map { ($0.id, $0) }) { first, _ in first }
        for entry in kept where !entry.program.isUntimed {
            try rows[entry.id]?.set(time: entry.entry.time, reminder: entry.entry.reminder)
        }
    }
}
