import Foundation

/// A page the reader keeps, by its first āyah.
public struct Bookmark: Identifiable, Sendable, Equatable {
    public let id: UUID
    /// The page's first āyah.
    public let ayahID: Int
    /// When it was kept.
    public let keptAt: Date
    /// Its place among the reader's bookmarks.
    public let position: Int

    public init(id: UUID = UUID(), ayahID: Int, keptAt: Date = .now, position: Int) {
        self.id = id
        self.ayahID = ayahID
        self.keptAt = keptAt
        self.position = position
    }
}
