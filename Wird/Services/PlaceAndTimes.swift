import Foundation
import Observation
import WirdDomain
import WirdStore

/// Where the reader is, as far as prayer times go by it.
@Observable
final class PlaceAndTimes {
    @ObservationIgnored let location: LocationProvider
    @ObservationIgnored private let prayer: PrayerSettingsStore

    init(location: LocationProvider, prayer: PrayerSettingsStore) {
        self.location = location
        self.prayer = prayer
    }

    /// What prayer times are worked out from. The last place stands once its permission has ended, as iPhone ends
    /// «Allow Once». Where location was refused there is none, though the last place is still kept.
    var context: EvaluationContext? {
        guard location.authorization != .denied else { return nil }
        return location.coordinate.map {
            EvaluationContext(coordinate: $0, parameters: prayer.parameters, timeZone: .autoupdatingCurrent)
        }
    }

    /// The day an instant falls in, which begins at Maghrib where a place is known.
    func day(of instant: Date) -> Date {
        ScheduleEvaluator().day(of: instant, context: context)
    }

    /// Whether the place is only remembered: iPhone does not give it any more.
    var isRemembered: Bool { location.authorization == .notDetermined }
}
