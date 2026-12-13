import Foundation

/// One sitting: a run of a Program, kept whether or not it is in My Wird.
public struct Sitting: Identifiable, Sendable, Equatable {
    public let id: UUID
    /// The Program that was said.
    public let programID: ContentID
    /// The entry it was said from — gone, perhaps, or `nil` where there was none.
    public let entryID: UUID?
    /// When its own window opened, or when it was begun where it has none. History keeps it under that day.
    public let openedAt: Date
    /// That day, at its noon. It is kept, so that History stands as it was when the place or its prayer times change.
    public var day: Date?
    /// When the period it belongs to began.
    public let periodStart: Date
    /// When that period ends.
    public let periodEnd: Date
    /// When its first act was.
    public let begunAt: Date
    /// When it was finished, or set aside for a fresh one — `nil` while it is open.
    public private(set) var endedAt: Date?
    /// Whether a reading in shares went on here from the place it had reached in the period before.
    public let isCarriedOver: Bool
    /// The Practices as they stood when it was begun, so a later edit does not rewrite the past.
    public private(set) var portion: [Practice]
    /// Keyed by `Practice.id`.
    public private(set) var progress: [ContentID: PracticeProgress]

    public init(
        id: UUID,
        programID: ContentID,
        entryID: UUID?,
        openedAt: Date,
        day: Date? = nil,
        periodStart: Date,
        periodEnd: Date,
        begunAt: Date,
        endedAt: Date?,
        isCarriedOver: Bool,
        portion: [Practice],
        progress: [ContentID: PracticeProgress]
    ) {
        self.id = id
        self.programID = programID
        self.entryID = entryID
        self.openedAt = openedAt
        self.day = day
        self.periodStart = periodStart
        self.periodEnd = periodEnd
        self.begunAt = begunAt
        self.endedAt = endedAt
        self.isCarriedOver = isCarriedOver
        self.portion = portion
        self.progress = progress
    }

    /// What was said of one Practice.
    public subscript(practiceID: ContentID) -> PracticeProgress {
        progress[practiceID] ?? .unbegun
    }
}

public extension Sitting {
    /// A fresh sitting, kept by the store from its first act on.
    init(saying practices: [Practice], in period: ResetPeriod, at instant: Date = .now) {
        self.init(saying: practices, in: period, at: instant, progress: [:], isCarriedOver: false)
    }

    /// The same sitting, begun at its first act: a screen can stand open for hours before it. One with no window of its
    /// own is kept under that day.
    func begun(at instant: Date) -> Sitting {
        Sitting(
            id: id, programID: programID, entryID: entryID, openedAt: openedAt == begunAt ? instant : openedAt,
            periodStart: periodStart, periodEnd: periodEnd, begunAt: instant, endedAt: endedAt,
            isCarriedOver: isCarriedOver, portion: portion, progress: progress
        )
    }

    /// The new period's sitting, going on from the place an unfinished reading in shares had reached.
    init(
        carryingOn unfinished: Sitting,
        saying practices: [Practice],
        in period: ResetPeriod,
        at instant: Date = .now
    ) {
        self.init(
            saying: practices,
            in: period,
            at: instant,
            progress: unfinished.progress.compactMapValues { $0.place.map { PracticeProgress(place: $0) } },
            isCarriedOver: true
        )
    }

    private init(
        saying practices: [Practice],
        in period: ResetPeriod,
        at instant: Date,
        progress: [ContentID: PracticeProgress],
        isCarriedOver: Bool
    ) {
        self.init(
            id: UUID(),
            programID: period.programID,
            entryID: period.entryID,
            openedAt: period.window?.startAt ?? instant,
            periodStart: period.startAt,
            periodEnd: period.endAt,
            begunAt: instant,
            endedAt: nil,
            isCarriedOver: isCarriedOver,
            portion: practices,
            progress: progress
        )
    }
}

public extension Sitting {
    /// When it was opened last: a reading in shares is opened again and again in its period.
    var lastOpenedAt: Date {
        progress.values.flatMap(\.openings).reduce(openedAt) { max($0, $1.openedAt) }
    }

    /// Whether every Practice in the Program is complete.
    func isComplete(over practices: [Practice]) -> Bool {
        !practices.isEmpty && practices.allSatisfy { self[$0.id].isCompleted }
    }

    /// Whether nothing is left to say in this window: the whole Program, or the share due in it.
    func isSaid(over practices: [Practice], in window: ScheduleWindow?) -> Bool {
        if isComplete(over: practices) {
            return true
        }
        guard let window, let reading = practices.first(where: { $0.share != nil }) else { return false }
        return self[reading.id].line(of: window.startAt)?.isRead ?? false
    }

    /// Whether anything was said in it. A place it only goes on from is nothing said.
    var isBegun: Bool {
        progress.values.contains { $0.count > 0 || $0.isCompleted || !$0.openings.isEmpty }
    }

    /// Whether something of this window was said, and not all of it.
    func isHalfSaid(over practices: [Practice], in window: ScheduleWindow?) -> Bool {
        guard !isSaid(over: practices, in: window) else { return false }
        if let window, let reading = practices.first(where: { $0.share != nil }) {
            return self[reading.id].line(of: window.startAt) != nil
        }
        return isBegun
    }

    /// Whether this time's share is read, or before its time one more than the last time's. A reading with no time has
    /// always a next share.
    func hasReadShare(of practice: Practice, in time: ReadingTime) -> Bool {
        guard let window = time.period.window else { return false }
        let progress = self[practice.id]
        let line = time.isEarly ? progress.earlyLine(since: window.startAt) : progress.line(of: window.startAt)
        return line?.isRead ?? false
    }

    /// The first Practice not yet complete — where execution resumes.
    func resumeIndex(over practices: [Practice]) -> Int? {
        practices.firstIndex { !self[$0.id].isCompleted }
    }

    /// Whether only finishing ends it.
    var isOpenEnded: Bool {
        periodEnd == ResetPeriod.openEnd
    }

    /// Whether this is the period's sitting. One that only finishing ends, and a reading carried over from the period
    /// before, leave at the opening after the one that finished them.
    func belongs(to period: ResetPeriod) -> Bool {
        guard programID == period.programID, isOpenEnded == period.isOpenEnded,
              isOpenEnded || periodStart.isSameOpening(as: period.startAt)
        else { return false }
        guard endedAt != nil, isOpenEnded || isCarriedOver else { return true }
        return period.window.map { window in
            progress.values.contains { $0.line(of: window.startAt) != nil }
        } ?? false
    }

    /// Whether its Program has opened again since, so that what is said now belongs to another sitting. One with no set
    /// time is never followed.
    func isFollowed(by period: ResetPeriod) -> Bool {
        period.window != nil && isOpenEnded == period.isOpenEnded && period
            .startAt >= periodStart && !belongs(to: period)
    }

    /// Gives one Practice another number in this sitting. A count already there is finished.
    mutating func setGoal(
        _ goal: Goal,
        of practiceID: ContentID,
        over practices: [Practice],
        at instant: Date = .now
    ) {
        portion = portion.map { $0.id == practiceID ? $0.counted(to: goal) : $0 }
        if progress[practiceID] != nil {
            apply(.advance(0, toward: goal), to: practiceID, over: practices, at: instant)
        }
    }

    /// Takes one act of the reader's, and ends the sitting once everything in it is said.
    mutating func apply(
        _ act: SittingAct,
        to practiceID: ContentID,
        over practices: [Practice],
        at instant: Date = .now
    ) {
        let wasComplete = isComplete(over: practices)
        progress[practiceID] = self[practiceID].applying(act, at: instant)
        if isComplete(over: practices) {
            endedAt = endedAt ?? instant
        } else if wasComplete {
            endedAt = nil
        }
    }
}
