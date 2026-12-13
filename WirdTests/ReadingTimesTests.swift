import Foundation
import Testing
@testable import Wird
import WirdData
import WirdDomain
import WirdStore

/// What goes from one part of the app to another: a reading, its reminder, its card, and the time and the place under
/// them all.
@MainActor
struct ReadingTimesTests {
    private let database: UserDatabase
    private let clock = Clock()
    private let locale = Locale(identifier: "en")

    init() throws {
        database = try UserDatabase(inMemory: true, logger: StoreLog())
    }

    // MARK: - A reminder stands for its own time

    @Test func markedInItsTimeOrAfterItAReminderMarksItsOwnTimeAndNoOther() async throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (last, next) = try windows(of: entry, in: app)

        clock.now = next.startAt + 60
        await app.reminders.markAsRead(reminder(of: entry, at: last))
        #expect(try #require(app.openings.kept(of: entry, in: last)).isComplete(over: entry.program.practices))
        #expect(app.openings.kept(of: entry, in: next) == nil, "yesterday's reminder marked today's")

        await app.reminders.markAsRead(reminder(of: entry, at: next))
        #expect(try #require(app.openings.kept(of: entry, in: next)).isComplete(over: entry.program.practices))
        #expect(app.stores.sittings.kept(limit: 9).sittings.count == 2)
    }

    @Test func markedBeforeItsTimeAReminderIsKeptAsEarlyAndDoesNotCount() async throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (_, next) = try windows(of: entry, in: app)

        clock.now = next.startAt - 600
        await app.reminders.markAsRead(reminder(of: entry, at: next))

        #expect(app.stores.sittings.kept(limit: 9).sittings.map(\.isOpenEnded) == [true])
        clock.now = next.startAt + 60
        #expect(app.openings.kept(of: entry, in: next) == nil)
        #expect(app.openings.reading(entry.program, as: entry)?.sitting.progress.isEmpty == true)
    }

    @Test func theSecondReminderOfAShareAddsNothingAndTheMenuHasNoMarkUntilTheNextShare() async throws {
        let app = app()
        let entry = try reading(in: app)
        let (last, next) = try windows(of: entry, in: app)

        clock.now = last.startAt + 60
        #expect(app.openings.canMarkAsRead(entry.program, as: entry))
        for edge in [ReminderKey.Edge.start, .end] {
            await app.reminders.markAsRead(reminder(of: entry, at: last, edge))
        }
        #expect(place(of: entry, in: app) == 1001)
        #expect(!app.openings.canMarkAsRead(entry.program, as: entry))

        clock.now = next.startAt - 600
        #expect(app.openings.canMarkAsRead(entry.program, as: entry, from: .coming), "reading ahead is possible")
        _ = app.openings.markAsRead(entry.program, as: entry, from: .coming, in: locale)
        #expect(place(of: entry, in: app) == 1002)
        #expect(!app.openings.canMarkAsRead(entry.program, as: entry, from: .coming), "and once")

        clock.now = next.startAt + 60
        #expect(app.openings.canMarkAsRead(entry.program, as: entry), "what is read early fills no time")
    }

    @Test func aReminderNeverMarksWhatMustBeAskedFirst() async throws {
        let app = app()
        let entry = try reading(in: app, resets: .weekly)
        let (last, _) = try windows(of: entry, in: app)
        clock.now = last.startAt + 60
        _ = app.openings.markAsRead(entry.program, as: entry, in: locale)
        clock.now += 8 * 86400
        let window = try #require(app.openings.time(of: entry.program, as: entry).period.window)

        await app.reminders.markAsRead(reminder(of: entry, at: window))
        #expect(
            app.reminders.arriving?.marks == true && app.reminders.arriving?.entryID == entry.id,
            "the app does not come forward"
        )
        #expect(app.openings.kept(of: entry, in: window) == nil, "it was marked unasked")

        let question = try #require(app.openings.markAsRead(entry.program, as: entry, in: locale))
        #expect(app.openings.answer(question, goingOn: true) == nil, "its answer marks, and opens nothing")
        #expect(place(of: entry, in: app) == 1002)
        #expect(app.openings.markAsRead(entry.program, as: entry, in: locale) == nil)
        #expect(place(of: entry, in: app) == 1002, "marked twice")
    }

    // MARK: - Before its time

    @Test func fromItsPageTheLastTimeIsGoneOnWithOnlyWhereItWasLeftHalfSaid() throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (last, next) = try windows(of: entry, in: app)
        let practices = entry.program.practices

        clock.now = next.startAt - 600
        #expect(try #require(app.openings.reading(entry.program, as: entry)).time.isEarly, "nothing was said then")

        clock.now = last.startAt + 60
        var opening = try #require(app.openings.reading(entry.program, as: entry))
        opening = app.openings.record(.setCompleted(true), on: practices[0].id, in: opening)
        clock.now = next.startAt - 600
        #expect(app.openings.reading(entry.program, as: entry)?.sitting.id == opening.sitting.id)
        #expect(try #require(app.openings.reading(entry.program, as: entry, from: .coming)).time.isEarly)

        opening = app.openings.record(.setCompleted(true), on: practices[1].id, in: opening)
        let early = try #require(app.openings.reading(entry.program, as: entry))
        #expect(early.time.isEarly && early.sitting.id != opening.sitting.id, "said in full, it is left alone")
        #expect(app.openings.renewed(opening)?.time.isEarly == nil, "not yet followed")
    }

    @Test func whatIsReadEarlyIsGoneOnWithUntilItsTimeComes() throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (_, next) = try windows(of: entry, in: app)
        let first = entry.program.practices[0].id

        clock.now = next.startAt - 600
        var early = try #require(app.openings.reading(entry.program, as: entry, from: .coming))
        early = app.openings.record(.setCompleted(true), on: first, in: early)
        for door in [ReadingDoor.coming, .program] {
            #expect(app.openings.reading(entry.program, as: entry, from: door)?.sitting.id == early.sitting.id)
        }
        #expect(app.openings.renewed(early) == nil)
        #expect(app.openings.again(early)?.time.isEarly == true)

        clock.now = next.startAt + 60
        let renewed = try #require(app.openings.renewed(early))
        #expect(!renewed.time.isEarly && renewed.sitting.progress.isEmpty)
    }

    // MARK: - The place, found and lost

    @Test func whatWasSaidWithNoPlaceIsSaidOnceThePlaceIsKnown() throws {
        let nowhere = app(at: .pinned(nil, .notDetermined))
        let entry = try adhkar(in: nowhere)
        let here = app()
        let (last, _) = try windows(of: entry, in: here)

        clock.now = last.startAt + 60
        var opening = try #require(nowhere.openings.reading(entry.program, as: entry))
        for practice in entry.program.practices {
            opening = nowhere.openings.record(.setCompleted(true), on: practice.id, in: opening)
        }
        #expect(here.openings.kept(of: entry, in: last)?.isComplete(over: entry.program.practices) == true)
    }

    @Test func withNoPlaceADailyProgramStartsOverAtMidnight() throws {
        let app = app(at: .pinned(nil, .denied))
        let entry = try adhkar(in: app)
        clock.now = Calendar.current.startOfDay(for: clock.now) + 23 * 3600
        let opening = try #require(app.openings.reading(entry.program, as: entry))
        let begun = app.openings.record(.setCompleted(true), on: entry.program.practices[0].id, in: opening)

        #expect(app.openings.reading(entry.program, as: entry)?.sitting.id == begun.sitting.id)
        clock.now += 2 * 3600
        let next = try #require(app.openings.reading(entry.program, as: entry))
        #expect(next.sitting.progress.isEmpty && !next.time.isEarly)
        #expect(app.openings.renewed(begun) != nil)
    }

    @Test func theLastPlaceStandsOncePermissionEndedAndNotOnceItWasRefused() {
        #expect(app(at: .pinned(AppModels.previewCoordinate, .notDetermined)).times.context != nil)
        #expect(app(at: .pinned(AppModels.previewCoordinate, .denied)).times.context == nil)
    }

    // MARK: - One reading open in two places

    @Test func anActGoesOnFromWhatWasSaidElsewhereMeanwhile() throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (last, _) = try windows(of: entry, in: app)
        let (first, second) = (entry.program.practices[0].id, entry.program.practices[1].id)
        clock.now = last.startAt + 60

        let behind = try #require(app.openings.reading(entry.program, as: entry))
        let front = try #require(app.openings.reading(entry.program, as: entry))
        let said = app.openings.record(.setCompleted(true), on: first, in: front)
        let after = app.openings.record(.setCompleted(true), on: second, in: behind)

        #expect(after.sitting.id == said.sitting.id, "a second sitting was begun")
        #expect(after.sitting.isComplete(over: entry.program.practices))
        #expect(app.openings.standing(front).sitting == after.sitting)
    }

    @Test func anActAfterItsSittingWasRemovedBeginsANewOne() throws {
        let app = app()
        let entry = try adhkar(in: app)
        let (last, _) = try windows(of: entry, in: app)
        clock.now = last.startAt + 60
        let opening = try #require(app.openings.reading(entry.program, as: entry))
        let said = app.openings.record(.setCompleted(true), on: entry.program.practices[0].id, in: opening)
        app.stores.sittings.remove(said.sitting.id)

        let after = app.openings.record(.setCompleted(true), on: entry.program.practices[1].id, in: said)
        #expect(after.sitting.id != said.sitting.id && after.sitting.progress.count == 1)

        app.stores.library.deleteProgram(entry.program.id)
        app.openings.record(.setCompleted(true), on: entry.program.practices[0].id, in: after)
        #expect(app.stores.sittings.kept(limit: 9).sittings.isEmpty, "a sitting of a Program that is gone")
    }

    @Test func aShareIsKeptUnderTheTimeItWasOpenedInAndOntoWhatWasMarkedSince() throws {
        let app = app()
        let entry = try reading(in: app)
        let (last, next) = try windows(of: entry, in: app)
        clock.now = last.startAt + 60
        let share = try #require(app.openings.share(of: entry.program, as: entry)?.share)

        clock.now = next.startAt + 60
        app.openings.read(share, through: share.ayat.upperBound)
        let kept = try #require(app.openings.kept(of: entry, in: next))[share.practice.id]
        #expect(kept.line(of: last.startAt)?.isRead == true && kept.line(of: next.startAt) == nil)
        #expect(app.openings.place(in: share) == 1001)

        _ = app.openings.markAsRead(entry.program, as: entry, in: locale)
        #expect(app.openings.place(in: share) == 1002, "the open share does not follow what is marked elsewhere")
    }

    // MARK: - Fixtures

    private final class Clock {
        var now = Date.noonInMakkah
    }

    /// The app over one database, as it stands at a place.
    private func app(at location: LocationProvider = .pinned(AppModels.previewCoordinate)) -> AppModels {
        .inMemory(
            Corpus(language: .english) { PreviewCorpusReader(language: $0, translation: $0) },
            database: database, location: location, now: { [clock] in clock.now }
        )
    }

    private func adhkar(in app: AppModels) throws -> MyWirdEntry {
        let id = try add(Schedule(resets: .daily, daily: Self.afternoon), isReading: false, to: app)
        for dhikr in [15, 16] {
            _ = app.stores.library.addPractice(to: id, selection: .dhikr(dhikrID: dhikr), goal: nil)
        }
        app.stores.myWird.add(id)
        return try #require(app.stores.myWird.programs.first { $0.program.id == id })
    }

    /// Seven āyāt, one each day.
    private func reading(in app: AppModels, resets: Schedule.Reset = .monthly) throws -> MyWirdEntry {
        let id = try add(Schedule(resets: resets, daily: Self.afternoon), isReading: true, to: app)
        app.stores.library.addPractice(
            to: id, selection: .quranSurah(surahID: 1), goal: nil, share: Share(amount: 1, unit: .ayat)
        )
        app.stores.myWird.add(id)
        return try #require(app.stores.myWird.programs.first { $0.program.id == id })
    }

    private func add(_ schedule: Schedule, isReading: Bool, to app: AppModels) throws -> ContentID {
        let collectionID = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        return try #require(
            app.stores.library.addProgram(to: collectionID, name: "Mine", schedule: schedule, isReading: isReading)
        )
    }

    private static let afternoon = DailyWindow(
        from: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0), until: AnchoredTime(anchor: .asr, offsetMinutes: 0)
    )

    /// The last that opened by now, and the one after it.
    private func windows(of entry: MyWirdEntry, in app: AppModels) throws -> (ScheduleWindow, ScheduleWindow) {
        let context = try #require(app.times.context)
        let last = ScheduleEvaluator().period(for: entry, at: clock.now, context: context).window
        let next = ScheduleEvaluator().period(for: entry, at: clock.now + 86400, context: context).window
        return try (#require(last), #require(next))
    }

    private func reminder(
        of entry: MyWirdEntry, at window: ScheduleWindow, _ edge: ReminderKey.Edge = .start
    ) -> ReminderKey {
        ReminderKey(entryID: entry.id, edge: edge, windowStart: window.startAt, shapedBy: [])
    }

    private func place(of entry: MyWirdEntry, in app: AppModels) -> Int? {
        app.openings.kept(of: entry.program, in: app.openings.time(of: entry.program, as: entry))?
            .progress.values.first?.place
    }
}
