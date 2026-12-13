import Foundation
import WirdDomain
import WirdUI

/// What Edit Program and the last step of New Program say of a Program's times.
struct WhenWords {
    /// Where the reader is, as far as it is known. With none there is no «Next».
    let context: EvaluationContext?
    let locale: Locale
    private let schedule = ScheduleEvaluator()

    /// «Every Friday, from Asr until Maghrib», «Every day, all day», and «One reading across the year.» after it where
    /// the reading does not start over each time.
    func rule(_ program: Program, _ schedule: Schedule) -> String {
        let line = daysAndHours(program, schedule)
        let span: LocalizedStringResource? = switch schedule.resets {
        case .weekly: "One reading across the week."
        case .monthly: "One reading across the month."
        case .yearly: "One reading across the year."
        case .daily, .never: nil
        }
        guard var span else { return line }
        span.locale = locale
        return String(localized: "rule.span \(line) \(String(localized: span))", locale: locale)
    }

    private func daysAndHours(_ program: Program, _ schedule: Schedule) -> String {
        let words = TimeWords(locale)
        let days = days(of: program)
        guard let hours = schedule.hours, !schedule.isAllDay else {
            return String(localized: "rule.all-day \(days)", locale: locale)
        }
        return String(
            localized: "rule.window \(days) \(words.inSentence(hours.from)) \(words.inSentence(hours.until))",
            locale: locale
        )
    }

    /// «Every Friday», «Every day».
    func days(of program: Program) -> String {
        let later = schedule.unplacedRound(at: .now, among: [program], in: .autoupdatingCurrent).later
        return program.daysLine(next: HijriDay(day: later.first?.day ?? .now, locale: locale), in: locale)
    }

    /// «Open now, until Isha.», «Next: Friday, from Asr · in 3 days.»
    func next(_ program: Program) -> String? {
        guard let context else { return nil }
        let words = TimeWords(locale)
        let now = Date.now
        if let open = schedule.windowsOpen(at: now, among: [program], context: context).first {
            return String(localized: "Open now, until \(words.inSentence(open.hours.until)).", locale: locale)
        }
        let year = now.addingTimeInterval(400 * 24 * 60 * 60)
        guard let window = schedule.windowsStarting(from: now, until: year, among: [program], context: context).first
        else { return nil }
        let days = Calendar.current.dateComponents(
            [.day], from: schedule.day(of: now, context: context), to: schedule.day(
                of: window.startAt,
                context: context
            )
        ).day ?? 0
        let from = words.inSentence(window.hours.from)
        let occurrence = switch days {
        case 0 ... 1: relative(days, style: .named)
        case 2 ... 6: HijriDay(day: window.startAt, locale: locale).weekday
        default: HijriDay(day: window.startAt, locale: locale).date
        }
        return days < 2
            ? String(localized: "Next: \(occurrence), from \(from).", locale: locale)
            : String(
                localized: "Next: \(occurrence), from \(from) · \(relative(days, style: .numeric)).",
                locale: locale
            )
    }

    /// «tomorrow», «in 3 days», as the phone says them.
    private func relative(_ days: Int, style: RelativeDateTimeFormatter.DateTimeStyle) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.dateTimeStyle = style
        formatter.formattingContext = .middleOfSentence
        return formatter.localizedString(from: DateComponents(day: days))
    }
}
