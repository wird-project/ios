import Foundation

/// Turns the corpus's schedules into windows, against an instant the caller supplies.
public struct ScheduleEvaluator: Sendable {
    public init() {}

    /// What is open at an instant, in the Programs' order.
    public func windowsOpen(
        at instant: Date,
        among programs: [some Scheduled],
        context: EvaluationContext
    ) -> [ScheduleWindow] {
        var almanac = Almanac(context: context)
        return candidates(dayOffsets: -1 ... 1, from: instant, among: programs, in: &almanac)
            .filter { $0.window.contains(instant) }
            .sorted { $0.position < $1.position }
            .map(\.window)
    }

    /// What opens between two instants, the second not included, in the order it opens.
    public func windowsStarting(
        from start: Date,
        until end: Date,
        among programs: [some Scheduled],
        context: EvaluationContext
    ) -> [ScheduleWindow] {
        guard end > start else { return [] }

        var almanac = Almanac(context: context)
        let lastDay = almanac.daysSpanned(from: start, to: end)
        return candidates(dayOffsets: -1 ... lastDay + 1, from: start, among: programs, in: &almanac)
            .filter { $0.window.startAt >= start && $0.window.startAt < end }
            .sorted(by: Self.byStartThenPosition)
            .map(\.window)
    }

    /// The next time a Program opens after an instant, however far: up to three years.
    public func nextWindow(
        of scheduled: some Scheduled, after instant: Date, context: EvaluationContext
    ) -> ScheduleWindow? {
        var almanac = Almanac(context: context)
        return almanac.nextWindow(for: scheduled, after: instant)
    }

    /// When a time of the day is, on the date of an instant.
    public func instant(of time: AnchoredTime, on date: Date, context: EvaluationContext) -> Date? {
        var almanac = Almanac(context: context)
        return almanac.instant(of: time, on: date)
    }

    /// The period a sitting begun or gone on with now belongs to. A window's sitting may be said until the Program next
    /// opens, so this is that of the last window that opened. With no place no prayer time is known, and it is that of
    /// the day; where the prayer times cannot be worked out, the sitting is kept with no time.
    public func period(for scheduled: some Scheduled, at instant: Date, context: EvaluationContext?) -> ResetPeriod {
        let untimed = ResetPeriod.untimed(scheduled.programID, entryID: scheduled.entryID)
        guard let schedule = scheduled.schedule else { return untimed }
        guard let context else { return periodOfTheDay(for: scheduled, under: schedule, at: instant) ?? untimed }
        var almanac = Almanac(context: context)
        return almanac.lastWindow(for: scheduled, at: instant).flatMap { almanac.period(of: $0, under: schedule) }
            ?? untimed
    }

    /// The period one window of a Program falls in.
    public func period(
        of window: ScheduleWindow,
        under schedule: Schedule,
        context: EvaluationContext
    ) -> ResetPeriod? {
        var almanac = Almanac(context: context)
        return almanac.period(of: window, under: schedule)
    }

    /// The day an instant belongs to, at its noon: from Maghrib to Maghrib, or the date itself where no place is known.
    public func day(of instant: Date, context: EvaluationContext?) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = context?.timeZone ?? .autoupdatingCurrent
        var almanac = context.map(Almanac.init)
        let day = almanac?.reckoned(at: instant) ?? instant
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
    }

    static func byStartThenPosition(
        _ lhs: (position: Int, window: ScheduleWindow),
        _ rhs: (position: Int, window: ScheduleWindow)
    ) -> Bool {
        lhs.window.startAt == rhs.window.startAt
            ? lhs.position < rhs.position
            : lhs.window.startAt < rhs.window.startAt
    }

    func candidates(
        dayOffsets: ClosedRange<Int>,
        from instant: Date,
        among programs: [some Scheduled],
        in almanac: inout Almanac
    ) -> [(position: Int, window: ScheduleWindow)] {
        var found: [(position: Int, window: ScheduleWindow)] = []
        for dayOffset in dayOffsets {
            guard let solarDate = almanac.solarDate(instant, addingDays: dayOffset) else { continue }
            for program in programs {
                if let window = almanac.window(for: program, startingOn: solarDate) {
                    found.append((program.position, window))
                }
            }
        }
        return found
    }
}
