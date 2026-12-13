import Foundation

/// A Collection of the reader's own.
public struct OwnCollection: Identifiable, Sendable, Equatable {
    public let id: ContentID
    /// The name the reader gave it.
    public let name: String
    /// What the reader wrote about it.
    public let summary: String?
    /// Its place among the reader's Collections.
    public let position: Int
    /// Its cover's colour.
    public let colour: CollectionColour

    public init(id: ContentID, name: String, summary: String?, position: Int, colour: CollectionColour = .rosewood) {
        self.id = id
        self.name = name
        self.summary = summary
        self.position = position
        self.colour = colour
    }
}
