import Foundation

/// Asr in the far north and south, followed from noon by the height of the sun. The Adhan library corrects its first
/// guess once, which leaves it up to hours off where the sun only just clears the horizon.
enum LowSunAsr {
    /// Nearer the equator the library is right to within a few minutes.
    static let fromLatitude = 65.0

    /// When a shadow has grown since noon by the length of what casts it, or by twice that. `nil` where the sun is too
    /// low at noon for any shadow.
    static func asr(near noon: Date, at place: Coordinate, shadowLength: Double) -> Date? {
        let noon = noon - sun(at: noon, over: place).hourAngle / 360 * 86400
        let highest = sun(at: noon, over: place).height
        guard highest > 0 else { return nil }
        let height = atan(1 / (shadowLength + 1 / tan(highest.radians))).degrees
        return stride(from: 0, to: 43200, by: 20).lazy.map { noon + $0 }
            .first { sun(at: $0, over: place).height <= height }
    }

    /// The height of the sun's middle and its way past the meridian, in degrees, to a hundredth, by the low precision
    /// formulas of the Astronomical Almanac.
    private static func sun(at instant: Date, over place: Coordinate) -> (height: Double, hourAngle: Double) {
        let days = instant.timeIntervalSinceReferenceDate / 86400 + 365.5
        let anomaly = (357.528 + 0.9856003 * days).radians
        let longitude = (280.460 + 0.9856474 * days + 1.915 * sin(anomaly) + 0.020 * sin(2 * anomaly)).radians
        let tilt = (23.439 - 0.0000004 * days).radians
        let ascension = atan2(cos(tilt) * sin(longitude), cos(longitude)).degrees
        let declination = asin(sin(tilt) * sin(longitude))
        let hourAngle = (280.46062 + 360.98564737 * days + place.longitude - ascension)
            .remainder(dividingBy: 360)
        let latitude = place.latitude.radians
        let height = asin(
            sin(latitude) * sin(declination) + cos(latitude) * cos(declination) * cos(hourAngle.radians)
        )
        return (height.degrees, hourAngle)
    }
}

private extension Double {
    var radians: Double { self * .pi / 180 }
    var degrees: Double { self * 180 / .pi }
}
