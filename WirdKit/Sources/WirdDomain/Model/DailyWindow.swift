/// The hours a Program takes of a day: from one prayer to another, or minutes before or after them.
public struct DailyWindow: Sendable, Equatable, Codable {
    /// Where the hours begin.
    public let from: AnchoredTime
    /// Where they end: the next time it comes round.
    public let until: AnchoredTime

    enum CodingKeys: String, CodingKey {
        case from
        case until = "to"
    }

    public init(from: AnchoredTime, until: AnchoredTime) {
        self.from = from
        self.until = until
    }
}

public extension DailyWindow {
    /// Maghrib to Maghrib: a whole day, as the Hijri day runs.
    static let allDay = DailyWindow(
        from: AnchoredTime(anchor: .maghrib, offsetMinutes: 0), until: AnchoredTime(anchor: .maghrib, offsetMinutes: 0)
    )

    /// The hours with another time at one of their ends.
    func with(_ end: KeyPath<DailyWindow, AnchoredTime>, _ time: AnchoredTime) -> DailyWindow {
        end == \.from ? DailyWindow(from: time, until: until) : DailyWindow(from: from, until: time)
    }

    /// These hours, or until Maghrib where the end no longer comes after the start.
    ///
    /// - Parameter keepsToItsDay: whether the Program chose the day, which ends at Maghrib.
    func fitted(keepsToItsDay: Bool) -> DailyWindow {
        prayers(for: \.until, keepsToItsDay: keepsToItsDay).contains(until.anchor)
            && minutes(for: \.until, keepsToItsDay: keepsToItsDay).contains(until.offsetMinutes)
            ? self
            : with(\.until, AnchoredTime(anchor: .maghrib, offsetMinutes: 0))
    }

    /// The prayers one end of the hours can stand at.
    func prayers(for end: KeyPath<DailyWindow, AnchoredTime>, keepsToItsDay: Bool) -> [PrayerAnchor] {
        keepsToItsDay && end == \.until ? from.endsInItsDay : PrayerAnchor.allCases
    }

    /// The minutes one end can stand from its prayer. A day the Program chose ends at Maghrib, so nothing stands after
    /// it, nor before a start of some minutes earlier.
    func minutes(for end: KeyPath<DailyWindow, AnchoredTime>, keepsToItsDay: Bool) -> ClosedRange<Int> {
        guard keepsToItsDay, end == \.until, until.anchor == .maghrib else { return AnchoredTime.offsets }
        guard from.anchor == .maghrib, from.offsetMinutes < 0 else { return AnchoredTime.offsets.lowerBound ... 0 }
        return min(from.offsetMinutes + Reminder.step, 0) ... 0
    }
}

extension DailyWindow {
    /// Whether a day that begins at Maghrib opens on the date before it.
    var opensTheEveningBefore: Bool {
        from.anchor.isInTheNight || (from.anchor == .maghrib && from.offsetMinutes >= 0)
    }
}
