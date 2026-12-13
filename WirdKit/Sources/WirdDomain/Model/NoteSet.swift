import Foundation

/// A Set of the reader's Notes.
public struct NoteSet: Identifiable, Sendable, Equatable {
    public var id: UUID
    /// The name the reader gave it.
    public var name: String
    /// Its place among the reader's Sets.
    public var position: Int

    public init(id: UUID, name: String, position: Int) {
        self.id = id
        self.name = name
        self.position = position
    }
}
