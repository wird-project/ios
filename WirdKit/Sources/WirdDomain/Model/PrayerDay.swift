import Foundation

/// The eight anchors of `PrayerAnchor`, resolved to instants for one solar date at one coordinate.
public struct PrayerDay: Sendable, Equatable {
    /// Dawn.
    public let fajr: Date
    /// When the sun rises.
    public let sunrise: Date
    /// Just after noon.
    public let dhuhr: Date
    /// In the afternoon, by the reader's choice for Asr.
    public let asr: Date
    /// Sunset, when the next religious day begins.
    public let maghrib: Date
    /// Nightfall.
    public let isha: Date
    /// Halfway from this Maghrib to the next Fajr.
    public let middleOfNight: Date
    /// Where the last third of that night begins.
    public let lastThirdOfNight: Date
    /// Whether the times are those of latitude 45°, as the sun does not rise or does not set at the place.
    public let isOfLatitude45: Bool

    public init(
        fajr: Date, sunrise: Date, dhuhr: Date, asr: Date,
        maghrib: Date, isha: Date, middleOfNight: Date, lastThirdOfNight: Date, isOfLatitude45: Bool
    ) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
        self.middleOfNight = middleOfNight
        self.lastThirdOfNight = lastThirdOfNight
        self.isOfLatitude45 = isOfLatitude45
    }

    /// The instant of one anchor.
    public subscript(anchor: PrayerAnchor) -> Date {
        switch anchor {
        case .fajr: fajr
        case .sunrise: sunrise
        case .dhuhr: dhuhr
        case .asr: asr
        case .maghrib: maghrib
        case .isha: isha
        case .middleOfNight: middleOfNight
        case .lastThirdOfNight: lastThirdOfNight
        }
    }
}
