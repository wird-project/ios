import Foundation
import SwiftData
import WirdDomain

@Model
final class AppSettings {
    var updatedAt: Date = Date.distantPast

    var calculationMethodCode: String = PrayerParameters.neutral.method.rawValue
    var asrMadhhabCode: String = PrayerParameters.neutral.madhhab.rawValue
    var highLatitudeRuleCode: String?

    var customFajrAngle: Double = TwilightAngles.muslimWorldLeague.fajr
    var customIshaAngle: Double = TwilightAngles.muslimWorldLeague.isha

    init() {}

    var prayerParameters: PrayerParameters {
        get {
            PrayerParameters(
                method: CalculationMethodID(rawValue: calculationMethodCode) ?? PrayerParameters.neutral.method,
                madhhab: AsrMadhhab(rawValue: asrMadhhabCode) ?? PrayerParameters.neutral.madhhab,
                highLatitudeRule: highLatitudeRuleCode.flatMap(HighLatitudeRule.init(rawValue:)),
                customAngles: TwilightAngles(fajr: customFajrAngle, isha: customIshaAngle)
            )
        }
        set {
            calculationMethodCode = newValue.method.rawValue
            asrMadhhabCode = newValue.madhhab.rawValue
            highLatitudeRuleCode = newValue.highLatitudeRule?.rawValue
            customFajrAngle = newValue.customAngles.fajr
            customIshaAngle = newValue.customAngles.isha
            updatedAt = .now
        }
    }
}
