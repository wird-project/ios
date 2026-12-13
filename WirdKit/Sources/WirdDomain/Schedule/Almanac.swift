import Foundation

/// The prayer times and the religious days of one place, each date worked out once.
struct Almanac {
    let prayerTimes = AdhanPrayerTimes()
    let context: EvaluationContext

    private static let endSearchDays = 2

    private let gregorian: Calendar
    private let hijri: Calendar
    private var resolved: [Date: PrayerDay?] = [:]

    init(context: EvaluationContext) {
        self.context = context
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = context.timeZone
        self.gregorian = gregorian
        hijri = HijriCalendar.calendar(in: context.timeZone)
    }

    func solarDate(_ instant: Date, addingDays days: Int) -> Date? {
        gregorian.date(byAdding: .day, value: days, to: gregorian.startOfDay(for: instant))
    }

    func daysSpanned(from start: Date, to end: Date) -> Int {
        gregorian.dateComponents(
            [.day], from: gregorian.startOfDay(for: start), to: gregorian.startOfDay(for: end)
        ).day ?? 0
    }

    mutating func day(on instant: Date) -> PrayerDay? {
        let key = gregorian.startOfDay(for: instant)
        if let cached = resolved[key] {
            return cached
        }
        let computed = prayerTimes.prayerDay(
            on: key, at: context.coordinate, using: context.parameters, in: context.timeZone
        )
        resolved[key] = computed
        return computed
    }

    mutating func instant(of time: AnchoredTime, on solarDate: Date) -> Date? {
        guard let day = day(on: solarDate) else { return nil }
        return day[time.anchor].addingTimeInterval(TimeInterval(time.offsetMinutes) * 60)
    }

    mutating func window(for scheduled: some Scheduled, startingOn solarDate: Date) -> ScheduleWindow? {
        guard let schedule = scheduled.schedule, let hours = schedule.hours else { return nil }
        let run: Run? = if let programHours = scheduled.programHours, schedule.selectsDays {
            ownRun(hours, on: solarDate, inADayOf: schedule, else: programHours)
        } else if let programHours = scheduled.programHours {
            ownRun(hours, on: solarDate) ?? self.run(programHours, on: solarDate)
        } else {
            self.run(hours, on: solarDate).flatMap { occurs(schedule, at: $0.start) ? $0 : nil }
        }
        return run.map {
            ScheduleWindow(
                programID: scheduled.programID, entryID: scheduled.entryID,
                startAt: $0.start, endAt: $0.end, hours: $0.hours
            )
        }
    }

    /// The instants between which hours run on one date.
    private struct Run {
        let start: Date
        let end: Date
        let hours: DailyWindow
    }

    /// From the first instant to the next time the second comes round.
    private mutating func run(_ hours: DailyWindow, on solarDate: Date, searching days: Int = endSearchDays) -> Run? {
        guard let start = instant(of: hours.from, on: solarDate) else { return nil }
        for daysAhead in 0 ... days {
            guard let endDate = self.solarDate(solarDate, addingDays: daysAhead),
                  let end = instant(of: hours.until, on: endDate),
                  end > start
            else { continue }
            return Run(start: start, end: end, hours: hours)
        }
        return nil
    }

    /// The reader's hours in a day of every day. On one where a prayer comes before the minutes after another are over,
    /// they would run on into the next, so there is none.
    private mutating func ownRun(_ hours: DailyWindow, on solarDate: Date) -> Run? {
        let (from, until) = (hours.from, hours.until)
        let endsTheSameDay = (from.anchor, from.offsetMinutes) < (until.anchor, until.offsetMinutes)
        return run(hours, on: solarDate, searching: endsTheSameDay ? 0 : 1)
    }

    /// The reader's hours in a day the Program chose, from Maghrib to Maghrib. The prayers say which day it is and the
    /// minutes never do, so hours that leave it give way to the Program's.
    private mutating func ownRun(
        _ hours: DailyWindow, on solarDate: Date, inADayOf schedule: Schedule, else programHours: DailyWindow
    ) -> Run? {
        guard let chosen = self.solarDate(solarDate, addingDays: hours.opensTheEveningBefore ? 1 : 0),
              schedule.occurs(onReckoned: chosen, gregorian: gregorian, hijri: hijri),
              let eve = self.solarDate(chosen, addingDays: -1),
              let dayBegins = day(on: eve)?.maghrib,
              let dayEnds = day(on: chosen)?.maghrib
        else { return nil }

        if let start = instant(of: hours.from, on: solarDate),
           let end = instant(of: hours.until, on: hours.until.anchor.isInTheNight ? eve : chosen),
           start >= dayBegins, start < dayEnds, end > start
        {
            let maghrib = AnchoredTime(anchor: .maghrib, offsetMinutes: 0)
            return end > dayEnds
                ? Run(start: start, end: dayEnds, hours: DailyWindow(from: hours.from, until: maghrib))
                : Run(start: start, end: end, hours: hours)
        }
        for date in [eve, chosen] {
            if let run = run(programHours, on: date), run.start >= dayBegins, run.start < dayEnds {
                return run
            }
        }
        return nil
    }

    static let nextSearchDays = 3 * 355

    mutating func nextWindow(for scheduled: some Scheduled, after instant: Date) -> ScheduleWindow? {
        for dayOffset in -1 ... Self.nextSearchDays {
            guard let solarDate = solarDate(instant, addingDays: dayOffset),
                  let window = window(for: scheduled, startingOn: solarDate),
                  window.startAt > instant
            else { continue }
            return window
        }
        return nil
    }

    mutating func lastWindow(for scheduled: some Scheduled, at instant: Date) -> ScheduleWindow? {
        for daysBack in -1 ... Self.nextSearchDays {
            guard let solarDate = solarDate(instant, addingDays: -daysBack),
                  let window = window(for: scheduled, startingOn: solarDate),
                  window.startAt <= instant
            else { continue }
            return window
        }
        return nil
    }

    mutating func period(of window: ScheduleWindow, under schedule: Schedule) -> ResetPeriod? {
        switch schedule.resets {
        case .daily:
            return ResetPeriod(window: window, startAt: window.startAt, endAt: window.endAt)
        case .never:
            return .unending(window)
        case .weekly, .monthly, .yearly:
            guard let day = reckoned(at: window.startAt),
                  let days = schedule.turn(around: day, gregorian: gregorian, hijri: hijri),
                  let start = maghrib(before: days.start),
                  let end = maghrib(before: days.end)
            else { return nil }
            return ResetPeriod(window: window, startAt: start, endAt: end)
        }
    }

    private mutating func maghrib(before date: Date) -> Date? {
        solarDate(date, addingDays: -1).flatMap { day(on: $0)?.maghrib }
    }

    mutating func lastMaghrib(atOrBefore instant: Date) -> Date? {
        for dayOffset in [0, -1] {
            guard let solarDate = solarDate(instant, addingDays: dayOffset),
                  let maghrib = day(on: solarDate)?.maghrib,
                  maghrib <= instant
            else { continue }
            return maghrib
        }
        return nil
    }

    func isSameDay(_ lhs: Date, _ rhs: Date) -> Bool {
        gregorian.isDate(lhs, inSameDayAs: rhs)
    }

    mutating func occurs(_ schedule: Schedule, at start: Date) -> Bool {
        guard schedule.selectsDays else { return true }
        guard let reckoned = reckoned(at: start) else { return false }
        return schedule.occurs(onReckoned: reckoned, gregorian: gregorian, hijri: hijri)
    }

    mutating func reckoned(at instant: Date) -> Date? {
        guard let day = day(on: instant) else { return nil }
        return HijriCalendar.reckoning(instant, maghrib: day.maghrib, in: context.timeZone)
    }
}
