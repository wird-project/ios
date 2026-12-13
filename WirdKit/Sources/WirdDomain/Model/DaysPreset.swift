/// The named days of the Days menu. They say how someone worships: read Rule 2 of `docs/rules.md` before changing one.
public enum DaysPreset: CaseIterable, Sendable {
    case everyDay
    case fridays, mondaysAndThursdays, mondays
    case whiteDays
    case shaban
    case ramadan, lastTen, oddNights, night27
    case eidAlFitr, sixOfShawwal
    case firstTenOfDhulHijjah, firstNineOfDhulHijjah, arafah, eidAlAdha, tashriq
    case muharram, ashura, tasuaAndAshura
    case sacredMonths

    /// The days of the week it takes; `nil` takes every one.
    public var weekly: [Weekday]? {
        switch self {
        case .fridays: [.fri]
        case .mondaysAndThursdays: [.mon, .thu]
        case .mondays: [.mon]
        default: nil
        }
    }

    /// The days of the Hijri month it takes; `nil` takes every one.
    public var days: [Int]? {
        switch self {
        case .whiteDays: [13, 14, 15]
        case .lastTen: Array(21 ... 30)
        case .oddNights: [21, 23, 25, 27, 29]
        case .night27: [27]
        case .eidAlFitr: [1]
        case .sixOfShawwal: Array(2 ... 30)
        case .firstTenOfDhulHijjah: Array(1 ... 10)
        case .firstNineOfDhulHijjah: Array(1 ... 9)
        case .arafah: [9]
        case .eidAlAdha: [10]
        case .tashriq: [11, 12, 13]
        case .ashura: [10]
        case .tasuaAndAshura: [9, 10]
        default: nil
        }
    }

    /// The Hijri months it takes; `nil` takes every one.
    public var months: [HijriMonth]? {
        switch self {
        case .ramadan, .lastTen, .oddNights, .night27: [.ramadan]
        case .eidAlFitr, .sixOfShawwal: [.shawwal]
        case .firstTenOfDhulHijjah, .firstNineOfDhulHijjah, .arafah, .eidAlAdha, .tashriq: [.dhuAlHijjah]
        case .muharram, .ashura, .tasuaAndAshura: [.muharram]
        case .shaban: [.shaban]
        case .sacredMonths: [.dhuAlQadah, .dhuAlHijjah, .muharram, .rajab]
        default: nil
        }
    }

    /// Whether a schedule comes on exactly these days.
    public func matches(_ schedule: Schedule) -> Bool {
        Set(schedule.weekly?.days ?? []) == Set(weekly ?? [])
            && Set(schedule.monthly?.hijriDays ?? []) == Set(days ?? [])
            && Set(schedule.yearly?.hijriMonths ?? []) == Set(months ?? [])
    }
}

public extension Schedule {
    /// The preset's days at the same hours, ended at Maghrib where a chosen day would no longer hold them.
    func on(_ preset: DaysPreset, keepingStart: Bool = false) -> Schedule {
        on(week: preset.weekly ?? [], days: preset.days ?? [], months: preset.months ?? [], keepingStart: keepingStart)
    }
}
