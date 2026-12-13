import SwiftUI
import WirdDomain

extension Program {
    static let waking = ContentID.shipped(101)

    func name(in locale: Locale) -> String {
        display(arabicUI: locale.language.languageCode == .arabic)?.text ?? ""
    }

    /// Its name and where it comes from, as it is shared. `nil` for the reader's own, which is never shared
    /// (docs/rules.md, the never-list, 8).
    func shared(from collection: ShippedCollection?, in locale: Locale) -> String? {
        guard id.shippedID != nil else { return nil }
        let source = [collection?.display(arabicUI: false)?.text, collection?.author].compactMap(\.self)
            .joined(separator: " · ")
        return [name(in: locale), source].joined(separator: "\n")
    }

    /// How often a Program of some days comes round, where one short phrase says it.
    func rhythm(on day: HijriDay) -> Text? {
        guard let schedule else { return nil }
        if schedule.isWeekly {
            return Text("Every \(day.weekdayAfterEvery)")
        }
        if schedule.yearly?.hijriMonths.count == 1, schedule.monthly?.hijriDays.count == 1 {
            return Text("Once a year")
        }
        return nil
    }

    /// The days it comes on, in a line of its own: «Every Friday», «9 Dhū al-Ḥijjah».
    func days(on day: HijriDay) -> String? {
        guard rhythm(on: day) != nil else { return nil }
        return schedule?.weekly == nil
            ? day.date
            : String(localized: "Every \(day.weekdayAfterEvery)", locale: day.locale)
    }

    /// What it holds, and how much: «11 adhkar», «Qur’an and dhikr, 13».
    var kinds: Text {
        let total = practices.count
        let dhikr = practices.count { $0.selection.corpus == .dhikr }
        let quran = practices.count { $0.selection.corpus == .quran }
        return switch (quran, dhikr) {
        case (0, total): Text("\(total) adhkar")
        case (0, 1) where total == 2: Text("kinds.note-one-dhikr")
        case (0, 1...) where dhikr < total: Text("kinds.note-dhikr")
        case (1, 0) where total == 1: Text("kinds.quran")
        case (1..., 1) where quran + dhikr == total: Text("kinds.quran-one-dhikr \(total)")
        case (1..., 2...) where quran + dhikr == total: Text("Qur’an and dhikr, \(total)")
        default: Text("\(total) Practices")
        }
    }

    /// When it begins, and what it holds.
    func detail(in locale: Locale, isLarge: Bool) -> Text {
        guard let start = schedule?.start(in: locale) else { return kinds }
        let isOneLine = !isLarge && Set(practices.map(\.selection.corpus)).count == 1
        let lines = Text("kinds.under-start \(start) \(kinds)")
        return isOneLine ? Text("\(start) · \(kinds)").accessibilityLabel(lines) : lines
    }

    func removal(in locale: Locale) -> String {
        String(localized: "“\(name(in: locale))” was removed. It stays in its Collection.", locale: locale)
    }

    func announceRemoval(in locale: Locale) {
        announce(removal(in: locale))
    }
}

extension Schedule {
    /// Comes on one day of every week.
    var isWeekly: Bool { weekly?.days.count == 1 && monthly == nil && yearly == nil }

    /// The prayer it opens at every day, where it opens right at one.
    func start(in locale: Locale) -> Text? {
        guard !selectsDays, !isAllDay, let from = hours?.from, from.offsetMinutes == 0 else { return nil }
        return Text("At \(from.anchor.name(in: ReaderStrings(locale)))")
    }
}
