import SwiftUI
import WirdDomain

/// The words for when an entry comes and when it reminds, each from a prayer and never a clock.
struct TimeWords {
    let strings: ReaderStrings
    let isLarge: Bool

    private var locale: Locale { strings.locale }

    nonisolated init(_ locale: Locale, isLarge: Bool = false) {
        strings = ReaderStrings(locale)
        self.isLarge = isLarge
    }

    // MARK: - From and Until

    /// «Sunrise», «20 min after Fajr», in a row of its own.
    func value(_ time: AnchoredTime) -> String {
        let name = time.anchor == .sunrise ? time.anchor.name(in: strings) : named(time.anchor)
        return time.offsetMinutes == 0 ? time.anchor.name(in: strings) : minutes(time.offsetMinutes, from: name)
    }

    /// «sunrise», «20 min after Fajr», after «from» or «until».
    func inSentence(_ time: AnchoredTime) -> String {
        time.offsetMinutes == 0 ? named(time.anchor) : minutes(time.offsetMinutes, from: named(time.anchor))
    }

    /// «at sunrise», «20 min after Fajr».
    func arrival(_ time: AnchoredTime) -> String {
        time.offsetMinutes == 0 ? strings.string("sentence.at \(named(time.anchor))") : inSentence(time)
    }

    /// «Your time: 30 min after Isha».
    func own(_ hours: DailyWindow) -> Text {
        Text(verbatim: strings.string("Your time: \(arrival(hours.from))"))
    }

    /// «Until Dhuhr · 11:52 AM», and the clock alone where the end is some minutes from a prayer.
    nonisolated func until(_ window: ScheduleWindow) -> String {
        let (end, clock) = (window.hours.until, window.endAt.clock(in: strings.locale))
        guard end.offsetMinutes == 0 else { return strings.string("Until \(clock)") }
        return strings.string("Until \(end.anchor.name(in: strings)) · \(clock)")
    }

    /// The minutes alone, where the prayer is named in the row above.
    func offset(_ minutes: Int) -> String {
        switch minutes {
        case 0: strings.string("On Time")
        case ..<0: strings.string("\(-minutes) min before")
        default: strings.string("\(minutes) min after")
        }
    }

    private func minutes(_ minutes: Int, from moment: String) -> String {
        minutes < 0
            ? strings.string("\(-minutes) min before \(moment)")
            : strings.string("\(minutes) min after \(moment)")
    }

    private func named(_ prayer: PrayerAnchor) -> String {
        switch prayer {
        case .sunrise: strings.string("sentence.sunrise")
        case .middleOfNight: strings.string("sentence.middle-of-night")
        case .lastThirdOfNight: strings.string("sentence.last-third")
        default: prayer.name(in: strings)
        }
    }

    // MARK: - The Program

    /// «Every day · From Fajr until Dhuhr». `next` is the day it next comes.
    func comes(_ program: Program, next: HijriDay) -> Text {
        guard let schedule = program.schedule, schedule.hours != nil else { return Text(verbatim: "") }
        let window = hours(schedule)
        let days = schedule.selectsDays ? program.days(on: next) : strings.string("Every day")
        guard let days else { return Text(verbatim: window) }
        let (first, second) = (Text(verbatim: days), Text(verbatim: window))
        return Text(isLarge ? "\(first)\n\(second)" : "\(first) · \(second)")
            .accessibilityLabel(Text("\(first), \(second)"))
    }

    /// «From Fajr until Dhuhr», «All day».
    func hours(_ schedule: Schedule) -> String {
        guard let hours = schedule.hours, !schedule.isAllDay else { return strings.string("All day") }
        return strings.string("From \(inSentence(hours.from)) until \(inSentence(hours.until))")
    }

    /// What stands under the reader's own time.
    func limits(_ program: Program, isOwn: Bool, next: HijriDay) -> String {
        guard let schedule = program.schedule, let hours = schedule.hours else { return "" }
        let name = program.name(in: strings.locale)
        if schedule.isWeekly {
            return strings.string(
                "time.weekly \(name) \(next.weekday) \(next.weekdayAfterEvery) \(next.eve.weekday)"
            )
        }
        if schedule.isAllDay {
            return strings.string("time.all-day \(name)")
        }
        let (from, until) = (inSentence(hours.from), inSentence(hours.until))
        return isOwn
            ? strings.string("time.shown \(name) \(from) \(until)")
            : strings.string("time.turn-on \(name) \(from) \(until)")
    }

    // MARK: - The reminder

    /// «15 min before Fajr», or «before it begins» where the start is itself some minutes from a prayer.
    func first(_ minutes: Int, of hours: DailyWindow) -> String {
        guard minutes != 0 else { return strings.string("On time, \(arrival(hours.from))") }
        return hours.from.offsetMinutes == 0
            ? value(hours.from.moved(by: minutes))
            : self.minutes(minutes, from: strings.string("moment.begins"))
    }

    func second(_ minutes: Int, of hours: DailyWindow) -> String {
        hours.until.offsetMinutes == 0
            ? value(hours.until.moved(by: minutes))
            : self.minutes(minutes, from: strings.string("moment.ends"))
    }

    /// When the reminder arrives. `canArrive` is off while notifications are, or no place is chosen.
    func arrives(_ reminder: Reminder, at schedule: Schedule, next: HijriDay, canArrive: Bool) -> String {
        guard let hours = schedule.hours else { return "" }
        let first = reminder.first.map { hours.from.moved(by: $0) }
        let second = reminder.second.map { hours.until.moved(by: $0) }
        let when: String
        switch (first, second) {
        case (nil, nil):
            return strings.string("Turn one on to be reminded.")
        case let (first?, second?):
            when = strings.string("arrives.twice \(arrival(first)) \(arrival(second))")
        case let (only?, nil), let (nil, only?):
            let isTheEveningBefore = only
                .anchor == .isha || (only.anchor == .maghrib && first != nil && hours.from.offsetMinutes >= 0)
            let day = isTheEveningBefore ? next.eve.weekday : next.weekday
            when = schedule.isWeekly ? strings.string("arrives.day \(arrival(only)) \(day)") : arrival(only)
        }
        let step = Numerals.string(Reminder.step, in: locale)
        return canArrive
            ? strings.string("The reminder arrives \(when). Each tap on + or − moves it by \(step) minutes.")
            : strings
                .string("After that, the reminder arrives \(when). Each tap on + or − moves it by \(step) minutes.")
    }
}
