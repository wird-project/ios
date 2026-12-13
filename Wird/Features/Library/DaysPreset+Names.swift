import SwiftUI
import WirdDomain

extension DaysPreset {
    static let groups: [(title: LocalizedStringKey, presets: [DaysPreset])] = [
        ("Every Week", [.fridays, .mondaysAndThursdays, .mondays]),
        ("Every Month", [.whiteDays]),
        ("Shaʿbān", [.shaban]),
        ("Ramadan", [.ramadan, .lastTen, .oddNights, .night27]),
        ("Shawwāl", [.eidAlFitr, .sixOfShawwal]),
        ("Dhū al-Ḥijjah", [.firstTenOfDhulHijjah, .firstNineOfDhulHijjah, .arafah, .eidAlAdha, .tashriq]),
        ("Muḥarram", [.muharram, .ashura, .tasuaAndAshura]),
        ("Across the Year", [.sacredMonths]),
    ]

    var name: LocalizedStringResource {
        switch self {
        case .everyDay: "days.every-day"
        case .fridays: "Fridays"
        case .mondaysAndThursdays: "Mondays and Thursdays"
        case .mondays: "Mondays"
        case .shaban: "Every Day of Shaʿbān"
        case .firstNineOfDhulHijjah: "The First Nine of Dhū al-Ḥijjah"
        case .muharram: "Every Day of Muḥarram"
        case .whiteDays: "The White Days"
        case .ramadan: "Every Day of Ramadan"
        case .lastTen: "The Last Ten of Ramadan"
        case .oddNights: "The Odd Nights of the Last Ten"
        case .night27: "The 27th Night"
        case .eidAlFitr: "The Day of Eid al-Fiṭr"
        case .sixOfShawwal: "The Six Days of Shawwāl"
        case .firstTenOfDhulHijjah: "The First Ten of Dhū al-Ḥijjah"
        case .arafah: "The Day of ʿArafah"
        case .eidAlAdha: "The Day of Eid al-Aḍḥā"
        case .tashriq: "The Days of Tashrīq"
        case .ashura: "ʿĀshūrāʾ"
        case .tasuaAndAshura: "Tāsūʿāʾ and ʿĀshūrāʾ"
        case .sacredMonths: "The Sacred Months"
        }
    }

    func name(in locale: Locale) -> String {
        var name = name
        name.locale = locale
        return String(localized: name)
    }
}
