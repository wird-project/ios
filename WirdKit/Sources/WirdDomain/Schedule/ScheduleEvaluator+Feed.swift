import Foundation

public extension ScheduleEvaluator {
    /// What My Wird shows at an instant, or `nil` where no prayer time can be worked out.
    func feed(at instant: Date, among programs: [some Scheduled], context: EvaluationContext) -> DayFeed? {
        var almanac = Almanac(context: context)
        guard let today = almanac.reckoned(at: instant) else { return nil }

        let near = candidates(dayOffsets: -2 ... 1, from: instant, among: programs, in: &almanac)
            .sorted(by: Self.byStartThenPosition)
            .map(\.window)
        let open = near.filter { $0.contains(instant) }
        let dayBegan = almanac.lastMaghrib(atOrBefore: instant)

        var feed = DayFeed(
            today: today,
            now: open.filter { !$0.hours.isAllDay },
            allDay: open.filter(\.hours.isAllDay),
            ended: near.filter { window in
                window.endAt <= instant && !window.hours.isAllDay && dayBegan.map { window.endAt > $0 } ?? false
                    && !open.contains { $0.entryID == window.entryID && $0.programID == window.programID }
            },
            coming: [],
            later: []
        )
        addNext(after: instant, among: programs, to: &feed, in: &almanac)
        return feed
    }

    /// Each Program's next opening. One of a chosen day stands under that day once it is more than a day away, and
    /// anything else under its prayer.
    private func addNext(
        after instant: Date, among programs: [some Scheduled], to feed: inout DayFeed, in almanac: inout Almanac
    ) {
        func selectsDays(_ window: ScheduleWindow) -> Bool {
            programs.first { $0.entryID == window.entryID && $0.programID == window.programID }?
                .schedule?.selectsDays ?? false
        }

        let horizon = instant.addingTimeInterval(24 * 60 * 60)
        let next = programs
            .compactMap { program -> (position: Int, window: ScheduleWindow)? in
                guard let schedule = program.schedule, schedule.selectsDays || !schedule.isAllDay else { return nil }
                return almanac.nextWindow(for: program, after: instant).map { (program.position, $0) }
            }
            .sorted(by: Self.byStartThenPosition)
            .map(\.window)

        for window in next {
            guard let day = almanac.reckoned(at: window.startAt) else { continue }
            let prayer = window.hours.from.anchor.prayer

            if window.startAt >= horizon, selectsDays(window) {
                if let last = feed.later.indices.last, almanac.isSameDay(feed.later[last].day, day) {
                    feed.later[last].windows.append(window)
                } else {
                    feed.later.append(DayFeed.Day(day: day, windows: [window]))
                }
            } else if let part = feed.coming.firstIndex(where: {
                $0.prayer == prayer && almanac.isSameDay($0.day, day)
            }) {
                feed.coming[part].windows.append(window)
            } else {
                feed.coming.append(DayFeed.Part(prayer: prayer, day: day, windows: [window]))
            }
        }
    }

    /// The reader's Programs under their prayers, and those of chosen days under the next of them.
    func unplacedRound<Item: Scheduled>(
        at instant: Date, among programs: [Item], in timeZone: TimeZone
    ) -> UnplacedRound<Item> {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let hijri = HijriCalendar.calendar(in: timeZone)
        let inOrder = programs.sorted { $0.position < $1.position }

        let parts = PrayerAnchor.prayers.compactMap { prayer -> UnplacedRound<Item>.Part? in
            let here = inOrder.filter { program in
                guard let schedule = program.schedule, !schedule.selectsDays, !schedule.isAllDay else { return false }
                return schedule.hours?.from.anchor.prayer == prayer
            }
            return here.isEmpty ? nil : UnplacedRound.Part(prayer: prayer, items: here)
        }

        var later: [Date: [Item]] = [:]
        for program in inOrder {
            guard let schedule = program.schedule, schedule.selectsDays else { continue }
            let day = (0 ... Almanac.nextSearchDays).lazy
                .compactMap { gregorian.date(byAdding: .day, value: $0, to: instant) }
                .first { schedule.occurs(onReckoned: $0, gregorian: gregorian, hijri: hijri) }
            if let day {
                later[day, default: []].append(program)
            }
        }
        return UnplacedRound(
            parts: parts,
            later: later.sorted { $0.key < $1.key }.map { UnplacedRound.Day(day: $0.key, items: $0.value) }
        )
    }
}
