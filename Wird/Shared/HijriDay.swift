import Foundation
import WirdDomain

/// The Hijri day as My Wird writes it: «Tuesday 6 Rajab», «الثلاثاء ٦ رجب». History has the Gregorian date beside it.
struct HijriDay {
    let day: Date
    let locale: Locale

    var weekday: String { string("\(weekday: .wide)") }

    var date: String { string("\(day: .defaultDigits) \(month: .wide)") }

    var weekdayAndDate: String { string("\(weekday: .wide) \(day: .defaultDigits) \(month: .wide)") }

    var yearlyDate: String { string("\(day: .defaultDigits) \(month: .wide) \(year: .defaultDigits)") }

    var gregorianDate: String { string("\(day: .defaultDigits) \(month: .wide)", in: .gregorian) }

    var yearlyGregorianDate: String {
        string("\(day: .defaultDigits) \(month: .wide) \(year: .defaultDigits)", in: .gregorian)
    }

    /// The evening a day begins on.
    var eve: HijriDay { HijriDay(day: day.addingTimeInterval(-24 * 60 * 60), locale: locale) }

    /// After «كل» the Arabic day stands without its article.
    var weekdayAfterEvery: String { Self.afterEvery(weekday) }

    static func afterEvery(_ weekday: String) -> String {
        let article = "\u{0627}\u{0644}"
        return weekday.hasPrefix(article) ? String(weekday.dropFirst(article.count)) : weekday
    }

    private func string(
        _ format: Date.FormatString,
        in calendar: Calendar = HijriCalendar.calendar(in: .autoupdatingCurrent)
    ) -> String {
        day.formatted(Date.VerbatimFormatStyle(
            format: format,
            locale: locale,
            timeZone: .autoupdatingCurrent,
            calendar: calendar
        ))
    }
}

extension Calendar {
    static var gregorian: Calendar { Calendar(identifier: .gregorian) }
}
