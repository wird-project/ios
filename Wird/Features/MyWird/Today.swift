import Foundation
import WirdDomain
import WirdStore

/// Today's page at one moment: what stands on it, where, and in which order.
struct Today {
    /// A Program that is to come.
    struct Row: Identifiable {
        let entry: MyWirdEntry
        /// When it opens, where a place is known.
        let window: ScheduleWindow?
        /// How far it is said today, where no place is known: there is no card for it then.
        let card: ProgramCard?

        var id: UUID { entry.id }
    }

    /// What opens in one prayer's part of a day.
    struct Part: Identifiable {
        let prayer: PrayerAnchor
        let day: Date
        /// Whether the part above is on another day.
        let beginsDay: Bool
        let rows: [Row]

        var id: String { "\(prayer.rawValue) \(Calendar.current.startOfDay(for: day))" }
    }

    /// What comes on one day after that.
    struct Day: Identifiable {
        let day: Date
        let rows: [Row]

        var id: Date { day }
    }

    /// An instant on the religious day it is, or on the calendar's where no place is known.
    let day: Date
    let hasPlace: Bool
    let isEmpty: Bool
    /// The Program of a reminder just touched, while its time is still to come.
    private(set) var arrived: Row?
    /// With no set time, and not begun.
    let atHand: [ProgramCard]
    /// Open until some time of the day.
    let open: [ProgramCard]
    /// Open all day, left half said, or begun with no set time.
    let begunOrAllDay: [ProgramCard]
    let parts: [Part]
    let later: [Day]

    /// The card the shelf opens on: the first not said, else the last.
    var firstToSay: Int { open.firstIndex { !$0.isSaid } ?? max(0, open.count - 1) }
}

extension Openings {
    /// What Today shows at this instant. The Program of a touched reminder stands before the others.
    func today(at now: Date, arriving reminder: ReminderArrival? = nil) -> Today {
        let entries = stores.myWird.programs
        let untimed = entries.filter(\.program.isUntimed).map { card(of: $0) }
        let begun = untimed.filter(\.said.isBegun), atHand = untimed.filter { !$0.said.isBegun }
        func leading(_ cards: [ProgramCard]) -> [ProgramCard] {
            cards.filter { $0.id == reminder?.entryID } + cards.filter { $0.id != reminder?.entryID }
        }
        func paired(_ windows: [ScheduleWindow]) -> [(entry: MyWirdEntry, window: ScheduleWindow)] {
            windows.compactMap { window in entries.first { $0.id == window.entryID }.map { ($0, window) } }
        }
        func rows(_ windows: [ScheduleWindow]) -> [Today.Row] {
            paired(windows).map { Today.Row(entry: $0.entry, window: $0.window, card: nil) }
        }
        func cards(_ windows: [ScheduleWindow]) -> [ProgramCard] {
            paired(windows).map { card(of: $0.entry, in: $0.window) }
        }
        guard let context = times.context,
              var feed = schedule.feed(at: now, among: entries, context: context)
        else {
            return unplaced(entries, at: now, atHand: atHand, begun: begun, leading: leading)
        }
        let arrived = reminder.flatMap { feed.take($0.entryID, openingAt: $0.windowStart) }
        let days = [feed.today] + feed.coming.map(\.day)
        return Today(
            day: feed.today, hasPlace: true, isEmpty: entries.isEmpty,
            arrived: arrived.flatMap { rows([$0]).first },
            atHand: atHand,
            open: leading(cards(feed.now)),
            begunOrAllDay: leading(cards(feed.allDay) + cards(feed.ended).filter(\.said.isBegun) + begun),
            parts: zip(days, feed.coming).map { before, part in
                Today.Part(
                    prayer: part.prayer, day: part.day,
                    beginsDay: !Calendar.current.isDate(part.day, inSameDayAs: before), rows: rows(part.windows)
                )
            },
            later: feed.later.map { Today.Day(day: $0.day, rows: rows($0.windows)) }
        )
    }

    /// With no place known every Program stands under its prayer, with no clock.
    private func unplaced(
        _ entries: [MyWirdEntry], at now: Date, atHand: [ProgramCard], begun: [ProgramCard],
        leading: ([ProgramCard]) -> [ProgramCard]
    ) -> Today {
        let round = schedule.unplacedRound(at: now, among: entries, in: .autoupdatingCurrent)
        let allDay = entries.filter { $0.schedule.map { $0.isAllDay && !$0.selectsDays } ?? false }
        func rows(_ items: [MyWirdEntry], areToday: Bool) -> [Today.Row] {
            items.map { entry in
                let card = areToday ? card(of: entry) : nil
                return Today.Row(entry: entry, window: nil, card: card?.said == .notBegun ? nil : card)
            }
        }
        return Today(
            day: now, hasPlace: false, isEmpty: entries.isEmpty, atHand: atHand, open: [],
            begunOrAllDay: leading(allDay.map { card(of: $0) } + begun),
            parts: round.parts.map {
                Today.Part(prayer: $0.prayer, day: now, beginsDay: false, rows: rows($0.items, areToday: true))
            },
            later: round.later.map {
                let isToday = Calendar.current.isDate($0.day, inSameDayAs: now)
                return Today.Day(day: $0.day, rows: rows($0.items, areToday: isToday))
            }
        )
    }
}
