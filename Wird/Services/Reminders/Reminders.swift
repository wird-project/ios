import Foundation
import Observation
import UserNotifications
import WirdDomain
import WirdStore
import WirdUI

/// Keeps the reminders iPhone holds as My Wird, what was said, the place and the texts ask for them.
@Observable
final class Reminders {
    /// Until when they are set.
    var horizon: Date? { scheduler.horizon }
    @ObservationIgnored let permission: ReminderPermission
    /// The one that was touched: Today comes forward with its Program first, until the app is left.
    var arriving: ReminderArrival?

    @ObservationIgnored private let stores: UserStores
    @ObservationIgnored private let times: PlaceAndTimes
    @ObservationIgnored private let openings: Openings
    @ObservationIgnored private let corpus: Corpus
    @ObservationIgnored private let scheduler: NotificationScheduler
    @ObservationIgnored private let texts: HeldTexts
    @ObservationIgnored private let now: () -> Date

    /// How long changes rest before one rebuild for all of them: a letter typed, a digit of an angle.
    private static let rest = Duration.milliseconds(300)

    init(
        stores: UserStores, times: PlaceAndTimes, openings: Openings, corpus: Corpus,
        center: any NotificationCentering, now: @escaping () -> Date
    ) {
        self.stores = stores
        self.times = times
        self.openings = openings
        self.corpus = corpus
        self.now = now
        texts = HeldTexts(corpus: corpus, notes: stores.notes, openings: openings)
        permission = ReminderPermission(center: center)
        scheduler = NotificationScheduler(center: center, sittings: stores.sittings)
    }

    /// Puts a Program in My Wird. One with a time of its own starts with its reminder on, and iPhone asks the first
    /// time.
    func addToMyWird(_ program: Program) {
        let isTimed = program.schedule?.opensWindow == true
        stores.myWird.add(program.id, reminder: isTimed ? Reminder(first: 0) : nil)
        askToRemind(of: program.id)
    }

    /// Where this Program has a reminder in My Wird, iPhone asks the first time.
    func askToRemind(of programID: ContentID) {
        if stores.myWird.entries.contains(where: { $0.programID == programID && $0.reminder != nil }) {
            Task { await permission.askOnce() }
        }
    }

    /// Rebuilds at each change of what a reminder goes by, for as long as it is awaited.
    func follow() async {
        for await _ in Observations({ [weak self] in self?.readWhatMovesThem() }) {
            rebuild(after: Self.rest)
        }
    }

    /// Reads all a reminder goes by, for the change of any of it to be noticed. A count alone moves none.
    func readWhatMovesThem() {
        _ = (stores.database.trouble, stores.myWird.programs, stores.sittings.completionRevision, stores.notes.all)
        _ = (times.context, times.isRemembered, corpus.quranRevision)
    }

    /// Rebuilds and waits for it. Where the caller is cancelled the rebuild stops too.
    func rebuildNow() async {
        let rebuilding = rebuild()
        await withTaskCancellationHandler { await rebuilding.value } onCancel: { rebuilding.cancel() }
    }

    /// «Mark as Read» on a reminder. Where the reading could go on from two places, Today comes forward on the question
    /// and nothing is marked.
    func markAsRead(_ reminder: ReminderKey) async {
        guard let entry = stores.myWird.programs.first(where: { $0.id == reminder.entryID }) else { return }
        if openings.markAsRead(reminderOf: entry, openingAt: reminder.windowStart, in: corpus.language.locale) != nil {
            arriving = ReminderArrival(reminder, marks: true)
        }
        await rebuildNow()
    }

    /// What could not be read is not taken for nothing there: the reminders already placed stay.
    @discardableResult func rebuild(after rest: Duration = .zero) -> Task<Void, Never> {
        scheduler.rebuild(after: rest) { [weak self] in
            guard let self, stores.database.trouble != .unread else { return nil }
            return await inputs()
        }
    }

    private func inputs() async -> ReminderInputs {
        let entries = stores.myWird.programs
        let held = await texts.data(of: entries.filter { $0.entry.reminder != nil })
        return ReminderInputs(
            now: now(),
            entries: entries,
            context: times.context,
            addsNone: times.isRemembered,
            strings: ReaderStrings(corpus.language.locale),
            corpusLanguage: corpus.language,
            heldOpen: held
        )
    }
}
