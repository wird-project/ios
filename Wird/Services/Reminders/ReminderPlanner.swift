import Foundation
import UserNotifications
import WirdDomain
import WirdStore
import WirdUI

nonisolated struct ReminderFire: Equatable {
    let entryID: UUID
    let programID: ContentID
    let position: Int
    let edge: ReminderKey.Edge
    let window: ScheduleWindow
    let firesAt: Date
}

nonisolated struct ReminderInputs {
    var now: Date
    var entries: [MyWirdEntry]
    var context: EvaluationContext?
    /// Whether the reminders already set are all there may be, at the times of the last place, until iPhone gives the
    /// place again.
    var addsNone = false
    var strings: ReaderStrings
    var corpusLanguage: WirdLanguage
    /// Each Program's texts, for the reminder held open.
    var heldOpen: [ContentID: Data] = [:]
}

nonisolated struct ReminderPlan {
    var requests: [UNNotificationRequest]
    var horizon: Date?
}

/// Plans away from the screen, and asks for what was said where that stands.
nonisolated struct ReminderPlanner {
    /// How many iOS holds of one app. One added past it is lost without an error.
    static let budget = 64

    /// How far ahead all are set. Past it each Program still has its next one.
    static let horizonDays = 35

    private static let lookbackDays = 1

    private static let day: TimeInterval = 86400

    let schedule: ScheduleEvaluator
    let sittings: SittingStore

    /// - Parameter held: the reminders iOS holds already.
    @concurrent func plan(_ inputs: ReminderInputs, over held: [ReminderKey] = []) async -> ReminderPlan {
        guard let context = inputs.context else { return ReminderPlan(requests: [], horizon: nil) }

        let notifying = notifying(in: inputs)
        guard !notifying.isEmpty else { return ReminderPlan(requests: [], horizon: nil) }

        let byEntry = Dictionary(uniqueKeysWithValues: notifying.map { ($0.entry.id, $0) })
        let end = inputs.now.addingTimeInterval(Double(Self.horizonDays) * Self.day)
        let windows = schedule.windowsStarting(
            from: inputs.now.addingTimeInterval(-Double(Self.lookbackDays) * Self.day), until: end,
            among: notifying.map(\.entry),
            context: context
        )

        var found: [ReminderFire] = []
        for window in windows {
            guard let notifying = window.entryID.flatMap({ byEntry[$0] }) else { continue }
            await found.append(contentsOf: fires(of: notifying, in: window, after: inputs.now, context: context))
        }
        let reminded = Set(found.map(\.entryID))
        var far: [ReminderFire] = []
        for notifying in notifying where !reminded.contains(notifying.entry.id) {
            guard let window = schedule.nextWindow(of: notifying.entry, after: end, context: context) else { continue }
            let next = await fires(of: notifying, in: window, after: inputs.now, context: context)
            far.append(contentsOf: next.min(by: Self.soonestFirst).map { [$0] } ?? [])
        }
        func kept(_ fires: [ReminderFire]) -> [ReminderFire] {
            fires.filter { fire in !inputs.addsNone || held.contains { $0.reminds(of: fire) } }
        }
        let (filled, last) = Self.fill(kept(found), far: kept(far))
        var requests: [UNNotificationRequest] = []
        for fire in filled {
            guard let notifying = byEntry[fire.entryID] else { continue }
            await requests.append(request(for: fire, of: notifying, isLast: fire == last, inputs: inputs, in: context))
        }

        return ReminderPlan(requests: requests, horizon: last?.firesAt)
    }

    /// The places iOS gives, soonest first: the next reminder of each entry, then as many of the others as there is
    /// room for. The last is the one that none before it is missing from.
    private static func fill(
        _ near: [ReminderFire], far: [ReminderFire]
    ) -> (filled: [ReminderFire], last: ReminderFire?) {
        var seen: Set<UUID> = []
        var next: [ReminderFire] = [], others: [ReminderFire] = []
        for fire in near.sorted(by: soonestFirst) + far.sorted(by: soonestFirst) {
            if seen.insert(fire.entryID).inserted {
                next.append(fire)
            } else {
                others.append(fire)
            }
        }
        let room = max(0, budget - next.count)
        let filled = (next.prefix(budget) + others.prefix(room)).sorted(by: soonestFirst)
        let missing = (next.dropFirst(budget) + others.dropFirst(room)).min(by: soonestFirst)
        let unbroken = near.filter { fire in filled.contains(fire) && missing.map { soonestFirst(fire, $0) } ?? true }
        return (filled, unbroken.max(by: soonestFirst) ?? filled.last)
    }

    private static func soonestFirst(_ lhs: ReminderFire, _ rhs: ReminderFire) -> Bool {
        lhs.firesAt == rhs.firesAt ? lhs.position < rhs.position : lhs.firesAt < rhs.firesAt
    }

    // MARK: - Which entries remind at all

    private struct Notifying {
        let entry: MyWirdEntry
        let reminder: Reminder

        var program: Program { entry.program }
    }

    private func notifying(in inputs: ReminderInputs) -> [Notifying] {
        inputs.entries.compactMap { entry in
            guard let reminder = entry.entry.reminder, reminder.first != nil || reminder.second != nil
            else { return nil }
            return Notifying(entry: entry, reminder: reminder)
        }
    }

    // MARK: - Which fires a window owes

    private func fires(
        of notifying: Notifying,
        in window: ScheduleWindow,
        after now: Date,
        context: EvaluationContext
    ) async -> [ReminderFire] {
        guard let schedule = notifying.entry.schedule,
              await !skips(notifying, in: window, under: schedule, at: now, context: context)
        else { return [] }

        return [
            Boundary(edge: .start, instant: window.startAt, offsetMinutes: notifying.reminder.first),
            Boundary(edge: .end, instant: window.endAt, offsetMinutes: notifying.reminder.second),
        ].compactMap { fire(at: $0, of: notifying, in: window, after: now) }
    }

    private struct Boundary {
        let edge: ReminderKey.Edge
        let instant: Date
        let offsetMinutes: Int?
    }

    private func fire(
        at boundary: Boundary,
        of notifying: Notifying,
        in window: ScheduleWindow,
        after now: Date
    ) -> ReminderFire? {
        guard let offsetMinutes = boundary.offsetMinutes else { return nil }
        let instant = boundary.instant.addingTimeInterval(Double(offsetMinutes) * 60)
        guard instant > now else { return nil }

        return ReminderFire(
            entryID: notifying.entry.id,
            programID: notifying.program.id,
            position: notifying.program.position,
            edge: boundary.edge,
            window: window,
            firesAt: instant
        )
    }

    /// A window not open yet can be said already only where the Program starts over less often than it opens.
    private func skips(
        _ notifying: Notifying,
        in window: ScheduleWindow,
        under schedule: Schedule,
        at now: Date,
        context: EvaluationContext
    ) async -> Bool {
        guard notifying.reminder.skipsIfRead, window.startAt <= now || schedule.resets != .daily,
              let period = self.schedule.period(of: window, under: schedule, context: context)
        else { return false }
        return await sittings.sittings(in: period).contains { $0.isSaid(over: notifying.program.practices, in: window) }
    }

    // MARK: - What the reader reads

    private func request(
        for fire: ReminderFire,
        of notifying: Notifying,
        isLast: Bool,
        inputs: ReminderInputs,
        in context: EvaluationContext
    ) async -> UNNotificationRequest {
        let name = notifying.program.display(arabicUI: inputs.corpusLanguage == .arabic)?.text ?? ""
        let words = notifying.reminder.words.flatMap { $0.allSatisfy(\.isWhitespace) ? nil : $0 }

        let content = UNMutableNotificationContent()
        content.title = words ?? name
        content.body = Self.line(for: fire, isLast: isLast, in: inputs.strings)
        content.categoryIdentifier = await asks(notifying, in: fire.window, context: context)
            ? ReminderDelegate.askingCategory
            : ReminderDelegate.category
        let quiet = notifying.reminder.isQuiet
        content.sound = quiet ? nil : .default
        content.interruptionLevel = quiet ? .passive : .active
        content.relevanceScore = fire.edge == .end ? 1 : 0.5
        content.threadIdentifier = notifying.program.id.identifierToken
        let held = inputs.heldOpen[notifying.program.id]
        content.userInfo = held.map { [HeldOpen.key: $0] } ?? [:]

        let key = ReminderKey(
            entryID: fire.entryID,
            edge: fire.edge,
            windowStart: fire.window.startAt,
            shapedBy: [
                content.title,
                content.body,
                content.threadIdentifier,
                quiet ? "quiet" : "",
                inputs.strings.language.rawValue,
                Self.instant(of: fire.firesAt),
                held.flatMap { String(bytes: $0, encoding: .utf8) } ?? "",
                content.categoryIdentifier,
            ]
        )

        return UNNotificationRequest(
            identifier: key.identifier,
            content: content,
            trigger: trigger(at: fire.firesAt, in: context)
        )
    }

    /// Whether «Mark as Read» would have to ask first where a reading the last week, month or year left goes on from.
    private func asks(_ notifying: Notifying, in window: ScheduleWindow, context: EvaluationContext) async -> Bool {
        guard notifying.program.sharedPractice != nil, let schedule = notifying.entry.schedule,
              let period = self.schedule.period(of: window, under: schedule, context: context)
        else { return false }
        return await sittings.unfinishedReading(before: period) != nil
    }

    /// What My Wird says of the entry at that moment: «Starts 11:52 AM», «Until Dhuhr · 11:52 AM», «Today».
    /// The last one set says that it is.
    private static func line(for fire: ReminderFire, isLast: Bool, in strings: ReaderStrings) -> String {
        let window = fire.window
        if isLast {
            return strings.string("Open Wird to keep your reminders coming.")
        }
        if window.hours.isAllDay {
            return strings.string("Today")
        }
        if fire.firesAt < window.startAt {
            return strings.string("Starts \(window.startAt.clock(in: strings.locale))")
        }
        return TimeWords(strings.locale).until(window)
    }

    private func trigger(at instant: Date, in context: EvaluationContext) -> UNCalendarNotificationTrigger {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = context.timeZone
        return UNCalendarNotificationTrigger(
            dateMatching: calendar.dateComponents(
                [.year, .month, .day, .hour, .minute, .second, .timeZone], from: instant
            ),
            repeats: false
        )
    }

    private static func instant(of date: Date) -> String {
        String(Int(date.timeIntervalSince1970.rounded()))
    }
}
