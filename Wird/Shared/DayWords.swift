import Foundation
import WirdDomain

/// The days a schedule comes on, in words: Custom's summaries and a Program's days line.
struct DayWords {
    private let locale: Locale
    private let ordinals = NumberFormatter()

    init(locale: Locale) {
        self.locale = locale
        ordinals.numberStyle = .ordinal
        ordinals.locale = locale
    }

    func weekday(_ day: Weekday) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        return calendar.weekdaySymbols[day.calendarValue - 1]
    }

    func month(_ month: HijriMonth) -> String {
        var calendar = HijriCalendar.calendar(in: .autoupdatingCurrent)
        calendar.locale = locale
        return calendar.monthSymbols[month.calendarValue - 1]
    }

    /// «1st», and in Arabic the number alone.
    func ordinal(_ day: Int) -> String {
        ordinals.string(from: day as NSNumber) ?? String(day)
    }

    func week(_ week: [Weekday]) -> String {
        guard !week.isEmpty else { return String(localized: "days.every-day", locale: locale) }
        let days = week.map { String(localized: "days.plural \(HijriDay.afterEvery(weekday($0)))", locale: locale) }
        return String(
            localized: "days.weekly.several \(days.formatted(.list(type: .and).locale(locale)))",
            locale: locale
        )
    }

    func days(_ days: [Int]) -> String {
        guard !days.isEmpty else { return String(localized: "days.every-day", locale: locale) }
        guard days.count <= 3 else { return String(localized: "days.count \(days.count)", locale: locale) }
        return days.map(ordinal).formatted(.list(type: .and).locale(locale))
    }

    func months(_ months: [HijriMonth]) -> String {
        guard !months.isEmpty else { return String(localized: "Every Month", locale: locale) }
        guard months.count <= 3 else { return String(localized: "months.count \(months.count)", locale: locale) }
        return months.map(month).formatted(.list(type: .and).locale(locale))
    }

    /// «Sundays and Mondays, in Shaʿbān and Ramaḍān»: the parts chosen, the months last.
    func line(_ schedule: Schedule) -> String {
        let week = schedule.weekly?.days ?? [], days = schedule.monthly?.hijriDays ?? []
        let parts = (week.isEmpty ? [] : [self.week(week)]) + (days.isEmpty ? [] : [self.days(days)])
        let chosen = parts.count == 2
            ? String(localized: "\(parts[0]), \(parts[1])", locale: locale)
            : parts.first ?? String(localized: "Every day", locale: locale)
        guard let months = schedule.yearly?.hijriMonths, !months.isEmpty else { return chosen }
        return String(localized: "days.in-months \(chosen) \(self.months(months))", locale: locale)
    }
}

extension Program {
    /// The days line of a Program's page and of Edit Program's When row.
    func daysLine(next: HijriDay, in locale: Locale) -> String {
        guard let schedule, schedule.selectsDays else { return String(localized: "Every day", locale: locale) }
        if let named = DaysPreset.allCases.first(where: { $0 != .everyDay && $0.matches(schedule) }) {
            return named.name(in: locale)
        }
        return days(on: next) ?? DayWords(locale: locale).line(schedule)
    }
}
