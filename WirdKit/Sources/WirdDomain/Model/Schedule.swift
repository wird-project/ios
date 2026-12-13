import Foundation

/// When a Program runs.
public struct Schedule: Sendable, Equatable, Codable {
    /// When a sitting starts over: at each opening, with the Hijri week, month or year, or never, which is a share's
    /// alone.
    public enum Reset: String, Sendable, Equatable, Codable, CaseIterable {
        case daily, weekly, monthly, yearly, never
    }

    /// When a sitting starts over.
    public let resets: Reset
    /// The hours it is open between.
    public let daily: DailyWindow?
    /// The days of the week it is for, or `nil` for all.
    public let weekly: WeeklyDays?
    /// The days of the Hijri month it is for, or `nil` for all.
    public let monthly: MonthlyHijriDays?
    /// The Hijri months it is for, or `nil` for all.
    public let yearly: YearlyHijriMonths?
    /// The day the reader chose for the week to turn on, where `resets` is weekly.
    public let weekStart: Weekday?

    enum CodingKeys: String, CodingKey {
        case resets, daily, weekly, monthly, yearly
        case weekStart = "week_start"
    }

    public init(
        resets: Reset,
        daily: DailyWindow?,
        weekly: WeeklyDays? = nil,
        monthly: MonthlyHijriDays? = nil,
        yearly: YearlyHijriMonths? = nil,
        weekStart: Weekday? = nil
    ) {
        self.resets = resets
        self.daily = daily
        self.weekly = weekly
        self.monthly = monthly
        self.yearly = yearly
        self.weekStart = weekStart
    }
}

public extension Schedule {
    /// Whether this Schedule picks particular days rather than running every one of them.
    var selectsDays: Bool {
        weekly != nil || monthly != nil || yearly != nil
    }

    /// The hours one run takes: its own, or the Maghrib-to-Maghrib pair a day selector implies.
    var hours: DailyWindow? {
        if let daily {
            return daily
        }
        guard selectsDays else { return nil }
        return .allDay
    }

    /// Whether this Schedule opens any window — one that opens none is refused, by the build and by authoring alike.
    var opensWindow: Bool {
        hours != nil
    }

    /// The same days at these hours, or as it stands where there are none.
    func at(_ hours: DailyWindow?) -> Schedule {
        guard let hours else { return self }
        return Schedule(
            resets: resets, daily: hours, weekly: weekly, monthly: monthly, yearly: yearly, weekStart: weekStart
        )
    }

    /// What a new Program comes with: every day, from Fajr until Isha.
    static let fajrToIsha = Schedule(resets: .daily, daily: DailyWindow(
        from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .isha, offsetMinutes: 0)
    ))

    /// These days at the same hours; an empty part takes every one. Starts Over goes back to Each Time where the days
    /// no longer offer it, unless it is kept, as a reading in shares keeps its own.
    func on(week: [Weekday], days: [Int], months: [HijriMonth], keepingStart: Bool = false) -> Schedule {
        let chosen = Schedule(
            resets: resets, daily: nil, weekly: week.isEmpty ? nil : WeeklyDays(days: week),
            monthly: days.isEmpty ? nil : MonthlyHijriDays(hijriDays: days),
            yearly: months.isEmpty ? nil : YearlyHijriMonths(hijriMonths: months), weekStart: weekStart
        )
        let fitting = keepingStart || chosen.startsOver.contains(resets) ? chosen : chosen.resetting(.daily)
        return fitting.at((daily ?? hours)?.fitted(keepsToItsDay: chosen.selectsDays))
    }

    /// Starts Over's choices for these days: Each Time, then each span that holds more than one of them.
    var startsOver: [Reset] {
        let days = (monthly?.hijriDays ?? Array(1 ... 30)).sorted()
        let week = weekly?.days ?? []
        let months = yearly?.hijriMonths ?? []
        let everyDay = days.count == 30
        let weekly = week.count != 1 && (everyDay || zip(days, days.dropFirst()).contains { $1 - $0 < 7 })
        let monthly = everyDay || (days.count > 1 && week.isEmpty)
        let yearly = !(months.count == 1 && days.count == 1 && week.isEmpty)
        return [.daily] + (weekly ? [.weekly] : []) + (monthly ? [.monthly] : []) + (yearly ? [.yearly] : [])
    }

    /// The same days and hours, starting over at another time.
    func resetting(_ reset: Reset) -> Schedule {
        Schedule(resets: reset, daily: daily, weekly: weekly, monthly: monthly, yearly: yearly, weekStart: weekStart)
    }
}
