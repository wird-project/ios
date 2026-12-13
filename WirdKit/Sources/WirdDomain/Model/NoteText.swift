import Foundation

/// One Note the reader wrote.
public struct NoteText: Identifiable, Sendable, Equatable {
    public var id: UUID
    /// The reader's title, which can be empty.
    public var title: String
    /// The reader's words.
    public var body: String

    public init(id: UUID, title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}
