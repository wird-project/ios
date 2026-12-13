import Foundation

/// An entry with the Program it points at.
public struct MyWirdEntry: Identifiable, Sendable, Equatable {
    /// The entry, with the reader's hours and reminder.
    public var entry: Entry
    /// The Program it points at.
    public let program: Program

    public init(entry: Entry, program: Program) {
        self.entry = entry
        self.program = program
    }

    public var id: UUID { entry.id }
}

public extension MyWirdEntry {
    /// When its reminder first arrives, or `nil` where it reminds of nothing.
    var remindsAt: AnchoredTime? {
        guard let hours = schedule?.hours, let reminder = entry.reminder else { return nil }
        return reminder.first.map { hours.from.moved(by: $0) } ?? reminder.second.map { hours.until.moved(by: $0) }
    }
}

public extension [MyWirdEntry] {
    /// Those that remind, by time of day from Fajr: in the order their reminders come on a date, or by their prayers
    /// where no place is known.
    func byReminder(on date: Date, in context: EvaluationContext?) -> [MyWirdEntry] {
        let byPrayer = compactMap { entry in entry.remindsAt.map { (entry: entry, time: $0) } }
            .sorted { ($0.time.anchor, $0.time.offsetMinutes) < ($1.time.anchor, $1.time.offsetMinutes) }
        guard let context else { return byPrayer.map(\.entry) }
        let evaluator = ScheduleEvaluator()
        return byPrayer
            .map { ($0.entry, evaluator.instant(of: $0.time, on: date, context: context) ?? .distantPast) }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }
}
