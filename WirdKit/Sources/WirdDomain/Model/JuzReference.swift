import Foundation

/// One juzʾ or ḥizb — a division of the muṣḥaf rather than a named surah, so it carries the āyāt it runs between.
public struct JuzReference: Identifiable, Sendable, Equatable {
    public let id: Int
    /// The āyah it opens on.
    public let first: AyahReference
    /// The āyah it closes on.
    public let last: AyahReference

    public init(id: Int, first: AyahReference, last: AyahReference) {
        self.id = id
        self.first = first
        self.last = last
    }
}
