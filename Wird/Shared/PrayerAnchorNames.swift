import Foundation
import WirdDomain

nonisolated extension PrayerAnchor {
    func name(in strings: ReaderStrings) -> String {
        strings.string(String.LocalizationValue(stringLiteral: titleKey))
    }

    private var titleKey: String {
        switch self {
        case .fajr: "Fajr"
        case .sunrise: "Sunrise"
        case .dhuhr: "Dhuhr"
        case .asr: "Asr"
        case .maghrib: "Maghrib"
        case .isha: "Isha"
        case .middleOfNight: "Middle of the night"
        case .lastThirdOfNight: "Last third of the night"
        }
    }
}
