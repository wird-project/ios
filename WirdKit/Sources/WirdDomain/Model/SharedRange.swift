import Foundation

/// A Qurʾān range cut by its share: every āyah in muṣḥaf order, with the unit it stands in.
public struct SharedRange: Sendable, Equatable {
    /// One āyah of the range.
    public struct Ayah: Sendable, Equatable {
        public let id: Int
        /// The number of its juzʾ, ḥizb or page, or its own place in the range where āyāt are counted.
        public let unit: Int

        public init(id: Int, unit: Int) {
            self.id = id
            self.unit = unit
        }
    }

    /// How many units one share has.
    public let amount: Int
    /// The range's āyāt, in muṣḥaf order.
    public let ayat: [Ayah]

    public init(amount: Int, ayat: [Ayah]) {
        self.amount = amount
        self.ayat = ayat
    }

    /// How many juzʾ, ḥizb, pages or āyāt it holds: the most one share can be.
    public var units: Int {
        guard let first = ayat.first?.unit, let last = ayat.last?.unit else { return 1 }
        return last - first + 1
    }

    /// The āyah the next share starts on, or `nil` where the range is finished.
    public func start(after place: Int?) -> Int? {
        ayat.first { $0.id > place ?? 0 }?.id
    }

    /// Every share from the place on, the next one first.
    public func shares(after place: Int?) -> [ArraySlice<Ayah>] {
        var rest = ayat.drop { $0.id <= place ?? 0 }
        var shares: [ArraySlice<Ayah>] = []
        while let first = rest.first {
            let share = rest.prefix { $0.unit < first.unit + amount }
            shares.append(share)
            rest = rest.dropFirst(share.count)
        }
        return shares
    }

    /// The last āyah of the share that starts here. It ends on the unit's own mark, so a unit already begun counts as
    /// one.
    public func end(from start: Int) -> Int? {
        guard let first = ayat.first(where: { $0.id == start }) else { return nil }
        return ayat.last { $0.unit < first.unit + amount }?.id
    }
}
