import Adhan
import Foundation

/// Prayer times computed with the Adhan library.
public struct AdhanPrayerTimes: Sendable {
    public init() {}

    /// The times of one date at one place. Where the sun does not rise or set, or casts no shadow at noon, they are
    /// those of latitude 45° on the same longitude.
    public func prayerDay(
        on date: Date,
        at coordinate: Coordinate,
        using parameters: PrayerParameters,
        in timeZone: TimeZone
    ) -> PrayerDay? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        guard let nextDate = calendar.date(byAdding: .day, value: 1, to: date) else { return nil }
        let at45 = Coordinate(latitude: coordinate.latitude < 0 ? -45 : 45, longitude: coordinate.longitude)
        func sun(on date: Date, at coordinate: Coordinate) -> (times: PrayerTimes, asr: Date)? {
            Self.sun(
                on: calendar.dateComponents([.year, .month, .day], from: date), at: coordinate, using: parameters
            )
        }

        let own = sun(on: date, at: coordinate)
        guard let (times, asr) = own ?? sun(on: date, at: at45),
              let next = sun(on: nextDate, at: coordinate) ?? sun(on: nextDate, at: at45)
        else { return nil }

        let night = next.times.fajr.timeIntervalSince(times.maghrib)
        return PrayerDay(
            fajr: times.fajr,
            sunrise: times.sunrise,
            dhuhr: times.dhuhr,
            asr: asr,
            maghrib: times.maghrib,
            isha: times.isha,
            middleOfNight: times.maghrib.addingTimeInterval(night / 2).toTheMinute,
            lastThirdOfNight: times.maghrib.addingTimeInterval(night * 2 / 3).toTheMinute,
            isOfLatitude45: own == nil
        )
    }

    /// The library's times, and Asr, which it gets wrong in the far north and south.
    private static func sun(
        on date: DateComponents, at coordinate: Coordinate, using parameters: PrayerParameters
    ) -> (times: PrayerTimes, asr: Date)? {
        guard let times = PrayerTimes(
            coordinates: coordinate.adhanCoordinates, date: date, calculationParameters: parameters.adhanParameters
        ) else { return nil }
        guard abs(coordinate.latitude) >= LowSunAsr.fromLatitude else { return (times, times.asr) }

        let asr = LowSunAsr.asr(
            near: times.dhuhr, at: coordinate, shadowLength: parameters.madhhab == .hanafi ? 2 : 1
        )
        return asr.map { (times, $0.addingTimeInterval(parameters.method.minutesAfterAsr * 60).toTheMinute) }
    }

    /// The rule the reader chose, or else the one for the latitude.
    public func highLatitudeRuleInForce(
        for parameters: PrayerParameters,
        at coordinate: Coordinate
    ) -> HighLatitudeRule {
        if let chosen = parameters.highLatitudeRule {
            return chosen
        }
        return HighLatitudeRule(Adhan.HighLatitudeRule.recommended(for: coordinate.adhanCoordinates))
    }
}

private extension Date {
    var toTheMinute: Date {
        Date(timeIntervalSinceReferenceDate: (timeIntervalSinceReferenceDate / 60).rounded() * 60)
    }
}

private extension Coordinate {
    var adhanCoordinates: Coordinates {
        Coordinates(latitude: latitude, longitude: longitude)
    }
}

private extension PrayerParameters {
    var adhanParameters: CalculationParameters {
        var parameters = method.adhanMethod.params
        if method == .custom {
            parameters.fajrAngle = customAngles.fajr
            parameters.ishaAngle = customAngles.isha
        }
        parameters.madhab = madhhab.adhanMadhab
        parameters.highLatitudeRule = highLatitudeRule?.adhanRule
        return parameters
    }
}

private extension CalculationMethodID {
    /// What the method adds to Asr, which the library adds too and does not say.
    var minutesAfterAsr: Double {
        switch self {
        case .dubai: 3
        case .turkey: 4
        default: 0
        }
    }

    var adhanMethod: CalculationMethod {
        switch self {
        case .muslimWorldLeague: .muslimWorldLeague
        case .egyptian: .egyptian
        case .karachi: .karachi
        case .ummAlQura: .ummAlQura
        case .dubai: .dubai
        case .moonsightingCommittee: .moonsightingCommittee
        case .northAmerica: .northAmerica
        case .kuwait: .kuwait
        case .qatar: .qatar
        case .singapore: .singapore
        case .tehran: .tehran
        case .turkey: .turkey
        case .custom: .other
        }
    }
}

private extension AsrMadhhab {
    var adhanMadhab: Madhab {
        switch self {
        case .standard: .shafi
        case .hanafi: .hanafi
        }
    }
}

private extension HighLatitudeRule {
    init(_ rule: Adhan.HighLatitudeRule) {
        switch rule {
        case .middleOfTheNight: self = .middleOfTheNight
        case .seventhOfTheNight: self = .seventhOfTheNight
        case .twilightAngle: self = .twilightAngle
        }
    }

    var adhanRule: Adhan.HighLatitudeRule {
        switch self {
        case .middleOfTheNight: .middleOfTheNight
        case .seventhOfTheNight: .seventhOfTheNight
        case .twilightAngle: .twilightAngle
        }
    }
}
