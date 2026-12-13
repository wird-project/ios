import Foundation

/// A moment of the day or night that hours are told from. Raw values are the corpus's stored names.
public enum PrayerAnchor: String, Sendable, Equatable, Codable, CaseIterable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha
    case middleOfNight = "middle_of_night"
    case lastThirdOfNight = "last_third_of_night"

    /// After Isha and before Fajr, so under the date of the evening it began on.
    var isInTheNight: Bool { [.isha, .middleOfNight, .lastThirdOfNight].contains(self) }

    /// Every anchor in its order through the religious day, which begins at Maghrib.
    public static let throughTheDay: [PrayerAnchor] = [
        .maghrib, .isha, .middleOfNight, .lastThirdOfNight, .fajr, .sunrise, .dhuhr, .asr,
    ]
}

public extension PrayerAnchor {
    /// The prayers a day is told by, from Fajr.
    static let prayers: [PrayerAnchor] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    /// The prayer whose part of the day this anchor falls in.
    var prayer: PrayerAnchor {
        switch self {
        case .fajr, .sunrise: .fajr
        case .dhuhr: .dhuhr
        case .asr: .asr
        case .maghrib: .maghrib
        case .isha, .middleOfNight, .lastThirdOfNight: .isha
        }
    }
}

extension PrayerAnchor: Comparable {
    /// In the order they come round on one date, from Fajr.
    public static func < (lhs: PrayerAnchor, rhs: PrayerAnchor) -> Bool {
        allCases.prefix { $0 != rhs }.contains(lhs)
    }
}
