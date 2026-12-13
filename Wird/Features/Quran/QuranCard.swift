import Foundation
import WirdDomain
import WirdStore

/// A Program that reads the Qurʾān, as the Qurʾān tab shows it today.
struct QuranCard: Identifiable {
    let card: ProgramCard
    /// The day it next comes, where that is not today.
    let next: Date?
    let rank: Rank

    /// In the order the cards stand.
    enum Rank: Int, Comparable {
        case dueNow, laterToday, untimed, notToday, read

        static func < (one: Rank, other: Rank) -> Bool {
            one.rawValue < other.rawValue
        }
    }

    var id: UUID { card.id }
}

extension Openings {
    /// Due now, later today, untimed, not due today, and what is read today last.
    func quranCards(at now: Date) -> [QuranCard] {
        let entries = stores.myWird.programs.filter(\.program.readsTheQuran)
        let feed = times.context.flatMap { schedule.feed(at: now, among: entries, context: $0) }
        let today = (feed?.coming ?? []).filter { Calendar.current.isDate($0.day, inSameDayAs: feed?.today ?? now) }
        let open = (feed?.now ?? []) + (feed?.allDay ?? [])
        let later = today.flatMap(\.windows)
        let days = (feed?.coming.map { ($0.day, $0.windows) } ?? []) + (feed?.later.map { ($0.day, $0.windows) } ?? [])
        return entries.map { entry in
            let isEntrys = { (window: ScheduleWindow) in window.entryID == entry.id }
            let card = card(of: entry, in: open.first(where: isEntrys) ?? later.first(where: isEntrys))
            let rank: QuranCard.Rank = if card.isSaid {
                .read
            } else if entry.program.isUntimed {
                .untimed
            } else if open.contains(where: isEntrys) {
                .dueNow
            } else {
                later.contains(where: isEntrys) ? .laterToday : .notToday
            }
            return QuranCard(card: card, next: days.first { $0.1.contains(where: isEntrys) }?.0, rank: rank)
        }
        .enumerated()
        .sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }
        .map(\.element)
    }

    /// «All day · Juzʾ 12», «After Isha · 30 āyāt», «After Fajr · Ḥizb 23 · Read».
    func detail(of quranCard: QuranCard, in locale: Locale) -> String {
        let card = quranCard.card
        let when = when(card.program, next: quranCard.next, in: locale)
        if card.isSaid, let read = readShare(of: card, in: locale) {
            return when.map {
                read.isJuzOrHizb
                    ? String(localized: "quran.part-read.m \($0) \(read.title)", locale: locale)
                    : String(localized: "quran.part-read.f \($0) \(read.title)", locale: locale)
            } ?? read.title
        }
        return switch (when, partToRead(of: card, in: locale)) {
        case let (when?, part?): String(localized: "quran.part \(when) \(part)", locale: locale)
        case let (when?, nil): when
        case let (nil, part?): part
        case (nil, nil): ""
        }
    }

    private func when(_ program: Program, next: Date?, in locale: Locale) -> String? {
        guard let schedule = program.schedule else { return nil }
        let words = TimeWords(locale)
        if schedule.isAllDay {
            return words.hours(schedule)
        }
        guard schedule.hours != nil else { return nil }
        if schedule.isWeekly {
            return HijriDay(day: next ?? .now, locale: locale).weekday
        }
        guard let from = schedule.hours?.from, from.offsetMinutes == 0 else { return words.hours(schedule) }
        return String(localized: "when.just-after \(from.anchor.name(in: ReaderStrings(locale)))", locale: locale)
    }
}
