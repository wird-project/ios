import Foundation

extension ScheduleEvaluator {
    /// The period by the calendar alone, where no place is known: a day runs from midnight to midnight.
    ///
    /// It begins at an hour less than half a day from any the Program can open at on that day, so that what was said is
    /// still found once a place is known.
    func periodOfTheDay(
        for scheduled: some Scheduled, under schedule: Schedule, at instant: Date
    ) -> ResetPeriod? {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .autoupdatingCurrent
        let hijri = HijriCalendar.calendar(in: gregorian.timeZone)
        let today = gregorian.startOfDay(for: instant)
        let day = (0 ... Almanac.nextSearchDays).lazy
            .compactMap { gregorian.date(byAdding: .day, value: -$0, to: today) }
            .first { schedule.occurs(onReckoned: $0, gregorian: gregorian, hijri: hijri) }
        guard let hours = schedule.hours, let day, let next = gregorian.date(byAdding: .day, value: 1, to: day)
        else { return nil }

        let opensTheEveningBefore = schedule.selectsDays && hours.opensTheEveningBefore
        let half: TimeInterval = opensTheEveningBefore ? 0 : 12 * 60 * 60
        let window = ScheduleWindow(
            programID: scheduled.programID, entryID: scheduled.entryID,
            startAt: day + half, endAt: next + half, hours: hours
        )
        switch schedule.resets {
        case .daily: return ResetPeriod(window: window, startAt: window.startAt, endAt: window.endAt)
        case .never: return .unending(window)
        case .weekly, .monthly, .yearly:
            return schedule.turn(around: day, gregorian: gregorian, hijri: hijri)
                .map { ResetPeriod(window: window, startAt: $0.start, endAt: $0.end) }
        }
    }
}
