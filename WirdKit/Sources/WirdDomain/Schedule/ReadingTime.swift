import Foundation

/// Where a reading is opened from, as far as that decides which time it belongs to.
public enum ReadingDoor: Sendable, Hashable {
    /// Its card, its page, the Library or Search.
    case program
    /// Its row among what comes on Today.
    case coming
    /// A reminder of the time that begins then.
    case reminder(Date)
}

/// Which time a reading belongs to.
public struct ReadingTime: Sendable, Equatable {
    /// The period of its time, or of the last one where it is early.
    public let period: ResetPeriod
    /// Whether it is read before its time. It is kept, and never fills the time that comes.
    public let isEarly: Bool

    public init(period: ResetPeriod, isEarly: Bool) {
        self.period = period
        self.isEarly = isEarly
    }

    /// The period its sitting is kept in. What is read early has a sitting of its own, except a share, which goes on
    /// from the place the reading's sitting knows.
    public func sittingPeriod(inShares: Bool) -> ResetPeriod {
        isEarly && !inShares ? .untimed(period.programID, entryID: period.entryID) : period
    }
}

public extension ScheduleEvaluator {
    /// Which time a reading opened now belongs to: the one that is open; before its time, none; and from the Program's
    /// own doors the last one, where `isHalfSaid` tells that it was left half said. A reminder stands for its own time
    /// from the moment that begins. With no place no prayer time is known, so nothing is early.
    func readingTime(
        of scheduled: some Scheduled, from door: ReadingDoor, at instant: Date, context: EvaluationContext?,
        isHalfSaid: (ResetPeriod) -> Bool
    ) -> ReadingTime {
        guard let context else {
            let instant = if case let .reminder(start) = door {
                min(start, instant)
            } else {
                instant
            }
            return ReadingTime(period: period(for: scheduled, at: instant, context: nil), isEarly: false)
        }
        let last = period(for: scheduled, at: instant, context: context)
        guard case let .reminder(start) = door,
              let window = window(of: scheduled, openingNear: start, context: context)
        else {
            let isOpen = last.window?.contains(instant) ?? true
            return ReadingTime(period: last, isEarly: !isOpen && (door == .coming || !isHalfSaid(last)))
        }
        return window.startAt > instant
            ? ReadingTime(period: last, isEarly: true)
            : ReadingTime(period: period(for: scheduled, at: window.startAt, context: context), isEarly: false)
    }

    /// The window that opened then. Another place or other hours move one by less than half a day.
    private func window(
        of scheduled: some Scheduled, openingNear start: Date, context: EvaluationContext
    ) -> ScheduleWindow? {
        var almanac = Almanac(context: context)
        return candidates(dayOffsets: -1 ... 1, from: start, among: [scheduled], in: &almanac)
            .map(\.window)
            .filter { $0.startAt.isSameOpening(as: start) }
            .min { abs($0.startAt.timeIntervalSince(start)) < abs($1.startAt.timeIntervalSince(start)) }
    }
}
