import Foundation
import WirdDomain

/// What History says of a day and of a sitting.
struct HistoryWords {
    let strings: ReaderStrings

    private var locale: Locale { strings.locale }

    init(_ locale: Locale) {
        strings = ReaderStrings(locale)
    }

    /// «Today», «Yesterday», the weekday within the week, then the date; and under it what is not said yet, in both
    /// calendars, with the years where it is not this one.
    func heading(of day: Date, today: Date) -> (title: String, dates: [String]) {
        let words = HijriDay(day: day, locale: locale)
        let age = Calendar.gregorian.dateComponents(
            [.day], from: Calendar.gregorian.startOfDay(for: day), to: Calendar.gregorian.startOfDay(for: today)
        ).day ?? 0
        let isThisYear = Calendar.gregorian.isDate(day, equalTo: today, toGranularity: .year)
        let hijri = isThisYear ? words.date : words.yearlyDate
        let gregorian = isThisYear ? words.gregorianDate : words.yearlyGregorianDate
        return switch age {
        case ...0: (strings.string("Today"), [hijri, gregorian])
        case 1: (strings.string("Yesterday"), [hijri, gregorian])
        case ..<7: (words.weekday, [hijri, gregorian])
        default: ("\(words.weekday) \(gregorian)", [hijri])
        }
    }

    /// A share read whole, or the pages read of it.
    func read(_ part: SharePart, at instant: Date) -> String {
        let clock = instant.clock(in: locale)
        if let pages = part.pages {
            return strings.string("Read \(pages) pages of \(part.title) · \(clock)")
        }
        return part.isJuzOrHizb
            ? strings.string("history.read-juz-or-hizb \(part.title) \(clock)")
            : strings.string("history.read-pages \(part.title) \(clock)")
    }

    /// What was kept and when, and nothing that is left.
    func said(_ sitting: Sitting, of program: Program, isToday: Bool, now: Date = .now) -> String {
        let clock = sitting.saidAt.clock(in: locale)
        let said = sitting.progress.values.count(where: \.isCompleted)
        if sitting.isComplete(over: sitting.portion) {
            let yesterday = Calendar.gregorian.date(byAdding: .day, value: -1, to: now) ?? now
            return isToday && Calendar.gregorian.isDate(sitting.saidAt, inSameDayAs: yesterday)
                ? strings.string("Said · last night, \(clock)")
                : strings.string("Said · \(clock)")
        }
        return said == 0 || sitting.isOpen(as: program)
            ? strings.string("Begun · \(clock)")
            : strings.string("\(said) Practices said · \(clock)")
    }
}
