import Foundation

/// What a schedule needs to become times: where the reader is and how they reckon the prayers.
public struct EvaluationContext: Sendable, Equatable {
    /// Where the reader is.
    public let coordinate: Coordinate
    /// The reader's choices for the prayer times.
    public let parameters: PrayerParameters
    /// The time zone dates are read in.
    public let timeZone: TimeZone

    public init(coordinate: Coordinate, parameters: PrayerParameters, timeZone: TimeZone) {
        self.coordinate = coordinate
        self.parameters = parameters
        self.timeZone = timeZone
    }
}
