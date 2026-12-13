import Foundation
import WirdDomain

/// The wird in the three ways a Program comes round, each in its own order.
struct WholeWird {
    /// In the reader's order.
    let whenItHappens: [MyWirdEntry]
    /// Through the day from Maghrib, then what is open all of it.
    let everyDay: [MyWirdEntry]
    /// The nearest first.
    let onItsDay: [(entry: MyWirdEntry, next: Date?)]

    init(_ entries: [MyWirdEntry], by schedule: ScheduleEvaluator, at now: Date) {
        let round = schedule.unplacedRound(at: now, among: entries, in: .autoupdatingCurrent)
        let evening: [PrayerAnchor] = [.maghrib, .isha]
        let parts = round.parts.filter { evening.contains($0.prayer) } + round.parts.filter {
            !evening.contains($0.prayer)
        }
        let daily = parts.flatMap(\.items)
        let dated = round.later.flatMap { later in later.items.map { (entry: $0, next: Date?.some(later.day)) } }

        whenItHappens = entries.filter(\.program.isUntimed)
        everyDay = daily + entries.filter { $0.schedule.map { $0.isAllDay && !$0.selectsDays } ?? false }
        onItsDay = dated + entries
            .filter { entry in entry.schedule?.selectsDays == true && !dated.contains { $0.entry.id == entry.id } }
            .map { ($0, nil) }
    }

    func group(of entry: MyWirdEntry) -> [MyWirdEntry] {
        [whenItHappens, everyDay, onItsDay.map(\.entry)].first { $0.contains { $0.id == entry.id } } ?? []
    }
}
