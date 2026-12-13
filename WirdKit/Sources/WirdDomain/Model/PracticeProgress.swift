import Foundation

/// The last recorded state of one Practice inside a sitting.
public struct PracticeProgress: Sendable, Equatable {
    /// What was read of a share at one opening of its Program.
    public struct Opening: Sendable, Equatable, Codable {
        /// When the Program's window opened, or when this was read where it has none.
        public let openedAt: Date
        /// The first āyah read.
        public let fromAyahID: Int
        /// The last āyah reached.
        public var throughAyahID: Int
        /// Whether the whole share was read.
        public var isRead: Bool
        /// Whether it was read before its time, so that it fills none.
        public let isEarly: Bool
        /// When it was read, or read on last. Builds up to 8 did not keep it.
        public let readAt: Date?

        public init(
            openedAt: Date, fromAyahID: Int, throughAyahID: Int, isRead: Bool, isEarly: Bool = false,
            readAt: Date? = nil
        ) {
            self.openedAt = openedAt
            self.fromAyahID = fromAyahID
            self.throughAyahID = throughAyahID
            self.isRead = isRead
            self.isEarly = isEarly
            self.readAt = readAt
        }

        /// Openings kept by builds up to 8 do not say whether they were early, nor when they were read.
        public init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            openedAt = try values.decode(Date.self, forKey: .openedAt)
            fromAyahID = try values.decode(Int.self, forKey: .fromAyahID)
            throughAyahID = try values.decode(Int.self, forKey: .throughAyahID)
            isRead = try values.decode(Bool.self, forKey: .isRead)
            isEarly = try values.decodeIfPresent(Bool.self, forKey: .isEarly) ?? false
            readAt = try values.decodeIfPresent(Date.self, forKey: .readAt)
        }
    }

    /// How many times it was said.
    public var count: Int
    /// Whether it is said: its number was reached, or the reader marked it.
    public var isCompleted: Bool
    /// The last āyah reached in a reading in shares; the next share starts after it.
    public var place: Int?
    /// What was read of a share, one line an opening, in order.
    public var openings: [Opening]

    public init(count: Int = 0, isCompleted: Bool = false, place: Int? = nil, openings: [Opening] = []) {
        self.count = count
        self.isCompleted = isCompleted
        self.place = place
        self.openings = openings
    }

    /// What a Practice nobody has touched reads as.
    public static let unbegun = PracticeProgress()
}

public extension PracticeProgress {
    /// The one place an act becomes progress, so the completion rule has a single site.
    func applying(_ act: SittingAct, at instant: Date) -> PracticeProgress {
        var next = self
        switch act {
        case let .advance(delta, goal):
            next.count = max(0, count + delta)
            if let goal, next.count >= goal.count ?? 1 {
                next.isCompleted = true
            }
        case let .setCompleted(completed):
            next.isCompleted = completed
        case .restart:
            next.count = 0
            next.isCompleted = false
        case let .setPlace(place):
            next.place = place
        case let .read(through, range, opening, isEarly):
            next.read(through: through, of: range, in: opening, isEarly: isEarly, at: instant)
        }
        return next
    }

    /// The line of this opening: the window's own, or with no window the last one left unfinished.
    func line(of opening: Date?) -> Opening? {
        guard let opening else { return openings.last.flatMap { $0.isRead ? nil : $0 } }
        return openings.last { !$0.isEarly && $0.openedAt.isSameOpening(as: opening) }
    }

    /// The last line read before its time since this opening.
    func earlyLine(since opening: Date?) -> Opening? {
        openings.last { $0.isEarly && $0.openedAt > opening ?? .distantPast }
    }

    private mutating func read(
        through ayahID: Int, of range: SharedRange, in time: Date?, isEarly: Bool, at instant: Date
    ) {
        guard let last = range.ayat.last?.id, let first = range.ayat.first?.id else { return }
        let reached = min(ayahID, last)
        let begun = lineToGoOn(through: reached, in: time, isEarly: isEarly)
        let start = begun?.fromAyahID ?? range.start(after: place)

        place = reached < first ? nil : reached
        isCompleted = reached == last
        openings.removeAll { $0 == begun }
        guard let start, reached >= start else { return }
        openings.append(Opening(
            openedAt: begun?.openedAt ?? (isEarly ? nil : time) ?? instant,
            fromAyahID: start,
            throughAyahID: reached,
            isRead: range.end(from: start).map { reached >= $0 } ?? false,
            isEarly: isEarly,
            readAt: instant
        ))
        openings.sort { $0.openedAt < $1.openedAt }
    }

    /// The window's line. One of no window is gone on with until it is read, and after that only where the reader goes
    /// back in it.
    private func lineToGoOn(through reached: Int, in time: Date?, isEarly: Bool) -> Opening? {
        if let time, !isEarly {
            return line(of: time)
        }
        let last = isEarly ? earlyLine(since: time) : openings.last
        return last.flatMap { $0.isRead && reached > $0.throughAyahID ? nil : $0 }
    }
}

public extension Date {
    /// Openings of one Program are about a day apart, and a change of place or of hours moves one by less than half of
    /// it.
    func isSameOpening(as other: Date) -> Bool {
        abs(timeIntervalSince(other)) < 12 * 60 * 60
    }
}
