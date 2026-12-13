import Foundation

/// What deleting one Set would destroy: the Notes it holds, and the Practices reading them.
public struct NoteSetReach: Sendable, Equatable {
    /// How many Notes it holds.
    public var notes: Int
    /// How many Practices read one of them.
    public var practices: Int

    public init(notes: Int, practices: Int) {
        self.notes = notes
        self.practices = practices
    }
}
