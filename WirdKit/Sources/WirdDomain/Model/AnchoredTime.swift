import Foundation

/// A time of day told by its prayer, and the minutes from it.
public struct AnchoredTime: Sendable, Equatable, Codable {
    /// The prayer or moment it is told from.
    public let anchor: PrayerAnchor
    /// The minutes after it, negative before.
    public let offsetMinutes: Int

    enum CodingKeys: String, CodingKey {
        case anchor
        case offsetMinutes = "offset_minutes"
    }

    public init(anchor: PrayerAnchor, offsetMinutes: Int) {
        self.anchor = anchor
        self.offsetMinutes = offsetMinutes
    }

    /// The minutes before and after a prayer that the reader can choose.
    public static let offsets = -180 ... 180

    /// Where hours that begin here can end in the same day: what comes after it, then Maghrib. Before Maghrib is the
    /// day's last part, and from Maghrib on its first.
    public var endsInItsDay: [PrayerAnchor] {
        anchor == .maghrib && offsetMinutes < 0
            ? [.maghrib]
            : PrayerAnchor.throughTheDay.drop { $0 != anchor }.dropFirst() + [.maghrib]
    }
}

public extension AnchoredTime {
    /// The time this many minutes after it, or before it where they are negative.
    func moved(by minutes: Int) -> AnchoredTime {
        AnchoredTime(anchor: anchor, offsetMinutes: offsetMinutes + minutes)
    }
}
