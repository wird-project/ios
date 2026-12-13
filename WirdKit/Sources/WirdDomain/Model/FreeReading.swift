import Foundation

/// Where a reading outside any Program was left.
public struct RecentPlace: Identifiable, Sendable, Hashable {
    public let id: UUID
    /// The āyah it was left at.
    public fileprivate(set) var ayahID: Int
    /// Whether the reader said they stopped at this āyah. Turning pages never moves such a place.
    public fileprivate(set) var isMarked: Bool
    /// When it was left there.
    public fileprivate(set) var leftAt: Date

    public init(id: UUID = UUID(), ayahID: Int, isMarked: Bool = false, leftAt: Date = .now) {
        self.id = id
        self.ayahID = ayahID
        self.isMarked = isMarked
        self.leftAt = leftAt
    }
}

/// The muṣḥaf open outside any Program. One reading is one place, which moves on with the reader.
public struct FreeReading: Sendable, Equatable {
    /// `nil` until the reader turns a page or marks an āyah, so a short look keeps nothing.
    public private(set) var place: RecentPlace?
    private var left: [RecentPlace?] = []

    /// A reading that goes on from a kept place, or a new one.
    public init(goingOnFrom place: RecentPlace? = nil) {
        self.place = place
    }

    /// The reader turned to the page this āyah begins. A marked place stays on its āyah.
    public mutating func move(to ayahID: Int, at instant: Date = .now) {
        var moved = place ?? RecentPlace(ayahID: ayahID, leftAt: instant)
        if !moved.isMarked {
            moved.ayahID = ayahID
        }
        moved.leftAt = instant
        place = moved
    }

    /// The reader read on line by line, where no āyah is marked by hand: a marked place they leave goes along again.
    mutating func leaveMark(for ayahID: Int) {
        if place?.ayahID != ayahID {
            place?.isMarked = false
        }
    }

    /// The reader said they stopped at this āyah.
    public mutating func mark(_ ayahID: Int, at instant: Date = .now) {
        place = RecentPlace(id: place?.id ?? UUID(), ayahID: ayahID, isMarked: true, leftAt: instant)
    }

    /// Leaves the place where it is and reads on elsewhere, from the place already kept there if there is one.
    public mutating func jump(to place: RecentPlace? = nil) {
        left.append(self.place)
        self.place = place
    }

    /// Returns to the reading the last jump left.
    public mutating func goBack() {
        if let place = left.popLast() {
            self.place = place
        }
    }
}
