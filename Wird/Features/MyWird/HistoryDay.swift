import Foundation
import WirdDomain

/// A sitting kept, or one opening of a reading in shares, which keeps one sitting for its whole period.
struct HistoryRow: Identifiable {
    let sitting: Sitting
    let opening: PracticeProgress.Opening?
    let day: Date

    var id: String {
        opening.map { "\(sitting.id) \($0.openedAt.timeIntervalSinceReferenceDate)" } ?? sitting.id.uuidString
    }

    /// When it was read, or its time began where a build up to 8 kept no more than that.
    var saidAt: Date { opening.map { $0.readAt ?? $0.openedAt } ?? sitting.saidAt }

    /// When its time began.
    var openedAt: Date { opening?.openedAt ?? sitting.openedAt }

    /// A reading in shares is a row for each opening, under the day that opening falls in.
    static func rows(of sitting: Sitting, dayOf: (Date) -> Date) -> [HistoryRow] {
        guard sitting.progress.values.contains(where: { $0.place != nil }) else {
            return [HistoryRow(sitting: sitting, opening: nil, day: sitting.day ?? sitting.openedAt)]
        }
        return sitting.progress.values.flatMap(\.openings).map {
            HistoryRow(sitting: sitting, opening: $0, day: dayOf($0.openedAt))
        }
    }
}

/// One day with something kept, the last said first.
struct HistoryDay: Identifiable {
    let day: Date
    let rows: [HistoryRow]

    var id: Date { day }

    /// The newest first. A day with nothing kept is not there. Where not all that was kept is read, what opened before
    /// `oldest` waits: a reading in shares goes back further than the sittings read with it.
    static func days(
        of kept: [Sitting], since oldest: Date? = nil, dayOf: (Date) -> Date = { $0 }
    ) -> [HistoryDay] {
        let rows = kept.flatMap { HistoryRow.rows(of: $0, dayOf: dayOf) }
            .filter { $0.openedAt >= oldest ?? .distantPast }
        return Dictionary(grouping: rows) {
            Calendar.gregorian.startOfDay(for: $0.day)
        }
        .map { HistoryDay(day: $0, rows: $1.sorted { $0.saidAt > $1.saidAt }) }
        .sorted { $0.day > $1.day }
    }
}

/// What stands in the place of a row that was removed.
enum HistoryStop: Hashable {
    case row(String)
    case day(Date)
    /// The words there are when nothing is kept.
    case empty
}

extension [HistoryDay] {
    /// The next row of its day or the one before it, then the next day's heading.
    func stop(after row: String) -> HistoryStop {
        guard let index = firstIndex(where: { $0.rows.contains { $0.id == row } }) else { return .empty }
        let rows = self[index].rows.map(\.id)
        if let next = rows.drop(while: { $0 != row }).dropFirst().first ?? rows.last(where: { $0 != row }) {
            return .row(next)
        }
        return (dropFirst(index + 1).first ?? prefix(index).last).map { .day($0.day) } ?? .empty
    }
}

extension Sitting {
    /// When it was finished, or begun where it was not.
    var saidAt: Date { isComplete(over: portion) ? endedAt ?? begunAt : begunAt }

    /// One with no set time, which goes on until it is finished or begun anew.
    func isOpen(as program: Program) -> Bool {
        program.isUntimed && endedAt == nil
    }
}
