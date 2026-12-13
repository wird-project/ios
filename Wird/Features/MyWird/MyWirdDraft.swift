import SwiftUI
import WirdDomain

/// My Wird while it is edited. Nothing of it is kept until Done.
struct MyWirdDraft {
    private let opened: [MyWirdEntry]
    /// What is left, in the reader's order.
    private(set) var entries: [MyWirdEntry]
    /// The last one taken out.
    private(set) var removed: MyWirdEntry?

    init(_ entries: [MyWirdEntry]) {
        opened = entries
        self.entries = entries
    }

    var hasChanges: Bool { entries.map(\.entry) != opened.map(\.entry) }

    /// Takes one out of its group, and gives the one that then stands in its place: the next, or the last.
    mutating func remove(_ entry: MyWirdEntry, from group: [MyWirdEntry]) -> UUID? {
        entries.removeAll { $0.id == entry.id }
        removed = entry
        return (group.drop { $0.id != entry.id }.dropFirst().first ?? group.last { $0.id != entry.id })?.id
    }

    /// Puts the entries of a group in another order. The others stay where they are.
    mutating func move(_ group: [MyWirdEntry], from places: IndexSet, to place: Int) {
        var ids = group.map(\.id)
        ids.move(fromOffsets: places, toOffset: place)
        let byID = Dictionary(entries.map { ($0.id, $0) }) { first, _ in first }
        entries = ProgramOrder.rearranging(ids, in: entries.map(\.id)).compactMap { byID[$0] }
    }

    /// Puts an entry with other hours or another reminder in the place of the one it was.
    mutating func change(_ entry: MyWirdEntry) {
        entries = entries.map { $0.id == entry.id ? entry : $0 }
    }
}
