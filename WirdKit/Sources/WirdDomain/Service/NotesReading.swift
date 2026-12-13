import Foundation

/// The reader's Notes, as a Practice reads them.
public protocol NotesReading {
    /// One Note the reader wrote, or `nil` when the store has no row for it.
    func note(id: UUID) throws -> NoteText?
}
