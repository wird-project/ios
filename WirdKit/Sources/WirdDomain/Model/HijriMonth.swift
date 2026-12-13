import Foundation

/// Raw values are the corpus's stored month names.
public enum HijriMonth: String, Sendable, Equatable, Codable, CaseIterable {
    case muharram, safar
    case rabiAlAwwal = "rabi_al_awwal"
    case rabiAlThani = "rabi_al_thani"
    case jumadaAlAwwal = "jumada_al_awwal"
    case jumadaAlThani = "jumada_al_thani"
    case rajab, shaban, ramadan, shawwal
    case dhuAlQadah = "dhu_al_qadah"
    case dhuAlHijjah = "dhu_al_hijjah"

    /// Umm al-Qura month numbers, Muharram first.
    public var calendarValue: Int {
        switch self {
        case .muharram: 1
        case .safar: 2
        case .rabiAlAwwal: 3
        case .rabiAlThani: 4
        case .jumadaAlAwwal: 5
        case .jumadaAlThani: 6
        case .rajab: 7
        case .shaban: 8
        case .ramadan: 9
        case .shawwal: 10
        case .dhuAlQadah: 11
        case .dhuAlHijjah: 12
        }
    }
}

/// Days 1…30 of a Hijri month.
public struct MonthlyHijriDays: Sendable, Equatable, Codable {
    /// The days' numbers in the month.
    public let hijriDays: [Int]

    enum CodingKeys: String, CodingKey {
        case hijriDays = "hijri_days"
    }

    public init(hijriDays: [Int]) {
        self.hijriDays = hijriDays
    }
}

/// The months of the Hijri year a Program is for.
public struct YearlyHijriMonths: Sendable, Equatable, Codable {
    /// The months.
    public let hijriMonths: [HijriMonth]

    enum CodingKeys: String, CodingKey {
        case hijriMonths = "hijri_months"
    }

    public init(hijriMonths: [HijriMonth]) {
        self.hijriMonths = hijriMonths
    }
}
