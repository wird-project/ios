import Foundation

extension Schedule {
    /// The days of the week, the Hijri month or the Hijri year this day stands in.
    func turn(around day: Date, gregorian: Calendar, hijri: Calendar) -> DateInterval? {
        switch resets {
        case .daily, .never:
            return nil
        case .weekly:
            let turnsOn = weekStart ?? weekly?.days.first ?? .sun
            let daysIn = (gregorian.component(.weekday, from: day) - turnsOn.calendarValue + 7) % 7
            guard let start = gregorian.date(byAdding: .day, value: -daysIn, to: gregorian.startOfDay(for: day)),
                  let end = gregorian.date(byAdding: .day, value: 7, to: start)
            else { return nil }
            return DateInterval(start: start, end: end)
        case .monthly:
            return hijri.dateInterval(of: .month, for: day)
        case .yearly:
            return hijri.dateInterval(of: .year, for: day)
        }
    }

    func occurs(onReckoned day: Date, gregorian: Calendar, hijri: Calendar) -> Bool {
        if let weekly {
            let weekday = gregorian.component(.weekday, from: day)
            guard weekly.days.contains(where: { $0.calendarValue == weekday }) else { return false }
        }

        guard monthly != nil || yearly != nil else { return true }
        let parts = hijri.dateComponents([.day, .month], from: day)
        guard let hijriDay = parts.day, let hijriMonth = parts.month else { return false }

        if let monthly, !monthly.hijriDays.contains(hijriDay) {
            return false
        }
        if let yearly, !yearly.hijriMonths.contains(where: { $0.calendarValue == hijriMonth }) {
            return false
        }
        return true
    }
}
