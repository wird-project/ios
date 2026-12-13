import Foundation
import WirdDomain
import WirdStore
import WirdUI

/// A Program of My Wird as it stands now, for its card on Today and on the Qurʾān tab: when it is open, and how much of
/// it is said.
struct ProgramCard: Identifiable {
    let entry: MyWirdEntry
    /// The time it is open in, where it has one.
    let window: ScheduleWindow?
    let said: Said
    /// How much of it is said, up to 1.
    let share: Double

    var id: UUID { entry.id }
    var program: Program { entry.program }
    var isSaid: Bool { said == .said }
}

extension Openings {
    /// A Program with what was said of it in this window, or with none in the time that opening it goes on with.
    func card(of entry: MyWirdEntry, in window: ScheduleWindow? = nil) -> ProgramCard {
        let practices = entry.program.practices
        let time = time(of: entry.program, as: entry)
        let sitting = kept(entry, in: window, or: time)
        var said = Said(sitting, over: practices, in: window ?? (time.isEarly ? nil : time.period.window))
        if said == .notBegun, entry.program.isUntimed, entry.entry.isShareOpened {
            said = .begun(complete: 0, next: 1, total: practices.count)
        }
        return ProgramCard(
            entry: entry, window: window, said: said,
            share: said == .said ? 1 : sitting?.fraction(over: practices) ?? 0
        )
    }

    private func kept(_ entry: MyWirdEntry, in window: ScheduleWindow?, or time: ReadingTime) -> Sitting? {
        window.map { kept(of: entry, in: $0) } ?? kept(of: entry.program, in: time)
    }

    // MARK: - Words

    /// «Said», or «Read» of a reading of the Qurʾān.
    func done(_ card: ProgramCard, in locale: Locale) -> String {
        card.program.readsTheQuran
            ? String(localized: "card.read", locale: locale)
            : String(localized: "Said", locale: locale)
    }

    /// What it holds: the part of the Qurʾān a reading reads, or how many Practices it has.
    func holding(_ card: ProgramCard, in locale: Locale) -> String {
        let read = card.isSaid ? readShare(of: card, in: locale)?.title : nil
        let part = card.program.readsTheQuran ? read ?? partToRead(of: card, in: locale) : nil
        return part ?? String(localized: "\(card.program.practices.count) Practices", locale: locale)
    }

    /// «Read · Juzʾ 12», «Continue · Practice 2 of 5», «3 Practices», «Said»: what its card, or its row where it has no
    /// card, says under its name.
    func line(_ card: ProgramCard, in locale: Locale) -> String {
        switch card.said {
        case .said:
            return done(card, in: locale)
        case let .begun(_, next, total) where card.program.sharedPractice == nil:
            let (next, total) = (next.written(in: locale), total.written(in: locale))
            return String(localized: "Continue · Practice \(next) of \(total)", locale: locale)
        default:
            let holding = holding(card, in: locale)
            return card.program.sharedPractice == nil
                ? holding
                : String(localized: "Read · \(holding)", locale: locale)
        }
    }

    /// What is read of it next: its share, or how many āyāt it has where it is read whole.
    func partToRead(of card: ProgramCard, in locale: Locale) -> String? {
        nextShare(of: card.program, as: card.entry, locale: locale) ?? size(of: card.program, in: locale)
    }

    /// The share read in its time, by its units.
    func readShare(of card: ProgramCard, in locale: Locale) -> SharePart? {
        guard let practice = card.program.sharedPractice,
              let opening = kept(card.entry, in: card.window, or: time(of: card.program, as: card.entry))?[practice.id]
                  .openings.last
        else { return nil }
        return part(of: opening, in: card.program, locale: locale)
    }

    /// «30 āyāt»: how much a reading read whole each time holds.
    private func size(of program: Program, in locale: Locale) -> String? {
        guard program.practices.count == 1, let practice = program.practices.first,
              let count = corpus.sharedRange(of: practice.selection, by: Share(amount: 1, unit: .ayat))?.ayat.count
        else { return nil }
        return String(localized: "\(count) āyāt", locale: locale)
    }
}
