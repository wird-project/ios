import Foundation
import Testing
import UserNotifications
@testable import Wird
import WirdDomain
import WirdStore

let riyadh = TimeZone(identifier: "Asia/Riyadh")!

private let evaluationContext = EvaluationContext(
    coordinate: AppModels.previewCoordinate, parameters: .neutral, timeZone: riyadh
)

/// A scheduler over Programs of a test's own, on a day in Makkah, and the reminders iOS would hold.
@MainActor
final class Bench {
    let stores: UserStores
    let center = RecordingNotificationCenter()
    let scheduler: NotificationScheduler
    private let programs: [Program]

    var context: EvaluationContext? = evaluationContext
    var addsNone = false
    var language: WirdLanguage = .english

    /// Each Program is in My Wird once.
    convenience init(programs: [Program]) throws {
        let database = try UserDatabase(inMemory: true, logger: StoreLog())
        let stores = UserStores(database: database) { ShippedLibrary(collections: [], programs: programs) }
        programs.forEach { stores.myWird.add($0.id) }
        self.init(over: stores)
    }

    /// The app at its next launch, over what another kept.
    init(over stores: UserStores) {
        self.stores = stores
        programs = stores.library.programs
        scheduler = NotificationScheduler(center: center, sittings: stores.sittings)
    }

    func remindEvery(_ reminder: Reminder = .both) {
        stores.myWird.keepTimeAndReminder(of: stores.myWird.programs.map { entry in
            var entry = entry
            entry.entry.reminder = reminder
            return entry
        })
    }

    func remind(_ entries: Set<UUID>) {
        stores.myWird.keepTimeAndReminder(of: stores.myWird.programs.map { entry in
            var entry = entry
            entry.entry.reminder = entries.contains(entry.id) ? .both : nil
            return entry
        })
    }

    func rebuild() async {
        await startRebuild().value
    }

    @discardableResult func startRebuild() -> Task<Void, Never> {
        let inputs = ReminderInputs(
            now: .noonInMakkah,
            entries: stores.myWird.programs,
            context: context,
            addsNone: addsNone,
            strings: ReaderStrings(language.locale),
            corpusLanguage: language
        )
        return scheduler.rebuild { inputs }
    }

    func fireDates() -> [Date] {
        center.requests.compactMap(fireDate(of:)).sorted()
    }

    func fireDate(of request: UNNotificationRequest) -> Date? {
        guard let trigger = request.trigger as? UNCalendarNotificationTrigger else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = riyadh
        return calendar.date(from: trigger.dateComponents)
    }

    func window(startingAt start: Date) -> ScheduleWindow? {
        ScheduleEvaluator()
            .windowsStarting(
                from: start,
                until: start.addingTimeInterval(1),
                among: programs,
                context: evaluationContext
            )
            .first
    }

    var openWindowStart: Date? {
        ScheduleEvaluator()
            .windowsOpen(at: .noonInMakkah, among: programs, context: evaluationContext)
            .first?
            .startAt
    }

    func remindsAboutTheWindow(startingAt start: Date, edge: ReminderKey.Edge) -> Bool {
        identifiers(edge: edge).contains { ReminderKey(identifier: $0)?.windowStart == start }
    }

    func identifiers(edge: ReminderKey.Edge) -> Set<String> {
        Set(center.requests.map(\.identifier).filter { ReminderKey(identifier: $0)?.edge == edge })
    }

    func completeTheOpenSitting() {
        guard let entry = stores.myWird.programs.first else { return }
        let period = ScheduleEvaluator().period(for: entry, at: .noonInMakkah, context: evaluationContext)
        var sitting = Sitting(saying: entry.program.practices, in: period, at: .noonInMakkah)
        for practice in entry.program.practices {
            sitting = stores.sittings.record(
                .setCompleted(true),
                on: practice.id,
                of: entry.program.practices,
                in: sitting
            )
        }
    }

    static func everyHour(count: Int) -> [Program] {
        (0 ..< count).map { wholeDay(id: 100 + $0, position: $0) }
    }

    /// On one day of one Hijri month.
    static func onceAYear(id: Int, month: HijriMonth, day: Int) -> Program {
        Program(
            id: .shipped(id), position: id, name: "PROGRAM \(id)", arabicName: nil,
            schedule: Schedule(
                resets: .daily, daily: wholeDay(id: id, position: 0).schedule?.daily,
                monthly: MonthlyHijriDays(hijriDays: [day]), yearly: YearlyHijriMonths(hijriMonths: [month])
            ),
            practices: wholeDay(id: id, position: 0).practices
        )
    }

    static func wholeDay(id: Int, position: Int, goals: Bool = true) -> Program {
        Program(
            id: .shipped(id),
            position: position,
            name: "PROGRAM \(id)",
            arabicName: nil,
            schedule: Schedule(
                resets: .daily,
                daily: DailyWindow(
                    from: AnchoredTime(anchor: .fajr, offsetMinutes: position),
                    until: AnchoredTime(anchor: .maghrib, offsetMinutes: position)
                )
            ),
            practices: [
                Practice(
                    id: .shipped(id * 10),
                    selection: .dhikr(dhikrID: 15),
                    goal: goals ? Goal(count: 3, open: false) : nil,
                    proof: []
                ),
            ]
        )
    }
}

extension Reminder {
    static let both = Reminder(first: -20, second: -5)

    static let everyPhraseShape = [both, Reminder(first: 0), Reminder(first: 45, second: -10)]
}
