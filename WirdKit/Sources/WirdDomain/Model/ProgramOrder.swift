import Foundation

/// The order the reader drags things into.
public enum ProgramOrder {
    /// Rearranges `ids` among the places they already hold in `order`, leaving every other id where it was.
    public static func rearranging(_ ids: [UUID], in order: [UUID]) -> [UUID] {
        let present = Set(order)
        var moving: [UUID] = []
        for id in ids where present.contains(id) && !moving.contains(id) {
            moving.append(id)
        }

        let places = Set(moving)
        var next = moving.makeIterator()
        return order.map { places.contains($0) ? (next.next() ?? $0) : $0 }
    }
}
