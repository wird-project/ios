import Foundation

/// What My Wird shows at one instant, nearest first.
public struct DayFeed: Sendable, Equatable {
    /// What opens in one prayer's part of one day.
    public struct Part: Sendable, Equatable {
        /// The prayer the part begins with.
        public let prayer: PrayerAnchor
        /// An instant on the religious day this part belongs to, ready to be formatted.
        public let day: Date
        /// What opens in it, in order.
        public internal(set) var windows: [ScheduleWindow]
    }

    /// What opens on one day past the next twenty-four hours.
    public struct Day: Sendable, Equatable {
        /// An instant on that religious day, ready to be formatted.
        public let day: Date
        /// What opens on it, in order.
        public internal(set) var windows: [ScheduleWindow]
    }

    /// An instant on the religious day it is now.
    public let today: Date
    /// Open, with an end inside the day.
    public let now: [ScheduleWindow]
    /// Open from one Maghrib to the next.
    public let allDay: [ScheduleWindow]
    /// Over since the day began at Maghrib, and not open again.
    public let ended: [ScheduleWindow]
    /// What opens next, under its prayer.
    public internal(set) var coming: [Part]
    /// What opens next on a day its schedule chose, later than the next twenty-four hours.
    public internal(set) var later: [Day]
}

public extension DayFeed {
    /// Takes an entry's opening out of what comes, to stand by itself, and leaves no part or day empty. `nil` where the
    /// one that began then is not among them.
    mutating func take(_ entryID: UUID, openingAt start: Date) -> ScheduleWindow? {
        func isIt(_ window: ScheduleWindow) -> Bool {
            window.entryID == entryID && window.startAt.isSameOpening(as: start)
        }
        let taken = (coming.flatMap(\.windows) + later.flatMap(\.windows)).first(where: isIt)
        for index in coming.indices {
            coming[index].windows.removeAll(where: isIt)
        }
        for index in later.indices {
            later[index].windows.removeAll(where: isIt)
        }
        coming.removeAll(where: \.windows.isEmpty)
        later.removeAll(where: \.windows.isEmpty)
        return taken
    }
}

public extension Schedule {
    /// Whether it is open from one Maghrib to the next.
    var isAllDay: Bool { hours?.isAllDay ?? false }
}

public extension DailyWindow {
    /// Whether the hours end at the time they begin, a day later.
    var isAllDay: Bool { from == until }
}
