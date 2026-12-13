import Foundation
import os
import Testing
import UserNotifications
@testable import Wird
import WirdData
import WirdDomain
import WirdStore
import WirdUI

@MainActor
struct ReminderSurfaceTests {

    // MARK: - Permission, asked once and only where a reminder is switched on

    @Test func theAskIsMadeOnceAndTheAnswerIsKept() async {
        let center = RecordingNotificationCenter()
        let permission = ReminderPermission(center: center)

        await permission.askOnce()
        await permission.askOnce()

        #expect(permission.state == .allowed)
        #expect(
            center.asks == 1,
            """
            iOS was asked \(center.asks) times. It shows the dialog once and answers from the stored \
            decision after that, so a second ask is a call that can only ever confirm the first
            """
        )
    }

    @Test func aRefusalIsRememberedRatherThanAskedAgain() async {
        let center = RecordingNotificationCenter()
        center.grants = false
        let permission = ReminderPermission(center: center)

        await permission.askOnce()
        await permission.askOnce()

        #expect(permission.state == .denied)
        #expect(center.asks == 1, "a reader who said no was asked \(center.asks) times")
    }

    @Test func aProgramWithATimeComesIntoMyWirdWithItsReminderOn() async throws {
        let center = RecordingNotificationCenter()
        let app = AppModels.inMemory(
            Corpus(language: .english) { try CorpusReader(language: $0, translation: $0, bundle: .main) },
            notificationCenter: center
        )
        let programs = app.stores.library.programs
        let untimed = try #require(programs.first { $0.schedule == nil })
        let timed = try #require(programs.first { $0.schedule?.opensWindow == true })

        app.reminders.addToMyWird(untimed)
        #expect(app.stores.myWird.entries.last?.reminder == nil)
        app.reminders.addToMyWird(timed)
        #expect(app.stores.myWird.entries.last?.reminder == Reminder(first: 0))
        while center.asks == 0 {
            await Task.yield()
        }
        #expect(center.asks == 1)
    }

    // MARK: - The horizon the Settings screen states

    @Test func theHorizonReachesTheContainerThatSettingsReads() async throws {
        let app = AppModels.preview(now: clock())
        let program = try #require(app.stores.library.programs.first, "the preview corpus vends no Program")
        app.stores.myWird.add(program.id)
        var entry = try #require(app.stores.myWird.programs.first)
        entry.entry.reminder = Reminder(first: 0)

        #expect(app.reminders.horizon == nil, "a library with no reminder already states a horizon")

        app.stores.myWird.keepTimeAndReminder(of: [entry])
        await app.reminders.rebuildNow()

        let horizon = try #require(
            app.reminders.horizon,
            "no horizon reached the app, so Settings § Notifications states nothing where it must state a date"
        )
        #expect(horizon > .noonInMakkah, "the stated horizon is already behind the reader")
    }

    @Test func whatCouldNotBeReadLeavesTheRemindersAsTheyAre() async throws {
        let center = RecordingNotificationCenter()
        let database = try UserDatabase(inMemory: true, logger: StoreLog())
        func launched(_ makeReader: @escaping () throws -> any CorpusReading) -> AppModels {
            .inMemory(
                Corpus(language: .english) { _ in try makeReader() },
                database: database, notificationCenter: center, now: clock()
            )
        }
        let whole = launched { PreviewCorpusReader(language: .english, translation: .english) }
        try whole.stores.myWird.add(#require(whole.stores.library.programs.first).id, reminder: Reminder(first: 0))
        await whole.reminders.rebuildNow()
        let placed = center.requests.count
        #expect(placed > 0)

        let broken = launched { throw CocoaError(.fileReadCorruptFile) }
        await broken.reminders.rebuildNow()

        #expect(broken.stores.database.trouble == .unread)
        #expect(center.requests.count == placed)
    }

    @Test func aCountMovesNoReminderUntilItFinishesAPractice() throws {
        let app = AppModels.preview(now: clock())
        let collectionID = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(app.stores.library.addProgram(to: collectionID, name: "Counted", schedule: nil))
        let goal = Goal(count: 2, open: false)
        _ = app.stores.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: goal)
        let program = try #require(app.stores.library.programs.first { $0.id == programID })
        var opening = try #require(app.openings.reading(program, as: nil))

        func count() {
            opening = app.openings.record(.advance(1, toward: goal), on: program.practices[0].id, in: opening)
        }
        #expect(!movesReminders(in: app, count))
        #expect(movesReminders(in: app, count))
    }

    @Test func aChangeOfMyWirdOfANoteOrOfThePrayerTimesMovesTheReminders() throws {
        let app = AppModels.preview(now: clock())
        let program = try #require(app.stores.library.programs.first)

        #expect(movesReminders(in: app) { app.stores.myWird.add(program.id) })
        #expect(movesReminders(in: app) { app.stores.notes.createSet(name: "Mine") })
        #expect(movesReminders(in: app) {
            app.stores.notes.create(in: nil, title: "", body: "Mine", firstSetNamed: "")
        })
        #expect(movesReminders(in: app) {
            var parameters = app.stores.prayer.parameters
            parameters.madhhab = .hanafi
            app.stores.prayer.set(parameters)
        })
        #expect(movesReminders(in: app) { app.stores.myWird.remove(app.stores.myWird.entries[0].id) })
    }

    private func movesReminders(in app: AppModels, _ change: () -> some Any) -> Bool {
        let moved = OSAllocatedUnfairLock(initialState: false)
        withObservationTracking { app.reminders.readWhatMovesThem() } onChange: { moved.withLock { $0 = true } }
        _ = change()
        return moved.withLock { $0 }
    }

    @Test(.timeLimit(.minutes(1))) func theRemindersAreSetAgainByThemselves() async throws {
        let app = AppModels.preview(now: clock())
        let program = try #require(app.stores.library.programs.first)
        let following = Task { await app.reminders.follow() }
        defer { following.cancel() }

        app.stores.myWird.add(program.id, reminder: Reminder(first: 0))
        while app.reminders.horizon == nil {
            try await Task.sleep(for: .milliseconds(50))
        }
        app.stores.myWird.remove(app.stores.myWird.entries[0].id)
        while app.reminders.horizon != nil {
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    @Test func oncePermissionEndedTheRemindersAlreadySetStayAndNoneIsAdded() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 2))
        let (reminded, other) = (bench.stores.myWird.programs[0], bench.stores.myWird.programs[1])
        bench.remind([reminded.id])
        await bench.rebuild()
        let held = Set(bench.center.requests.map(\.identifier))
        #expect(!held.isEmpty)

        bench.addsNone = true
        await bench.rebuild()
        #expect(Set(bench.center.requests.map(\.identifier)) == held)

        bench.remind([reminded.id, other.id])
        await bench.rebuild()
        #expect(Set(bench.center.requests.map(\.identifier)) == held, "one was added with no place")

        bench.remind([other.id])
        await bench.rebuild()
        #expect(bench.center.requests.isEmpty, "the reader took it back")
    }

    @Test func markAsReadSaysEveryPracticeToItsCount() async throws {
        let app = AppModels.preview(now: clock())
        let collectionID = try #require(app.stores.library.createCollection(name: "Mine", summary: nil))
        let allDay = DailyWindow(
            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0),
            until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
        )
        let programID = try #require(
            app.stores.library.addProgram(
                to: collectionID,
                name: "Counted",
                schedule: Schedule(resets: .daily, daily: allDay)
            )
        )
        _ = app.stores.library.addPractice(
            to: programID,
            selection: .dhikr(dhikrID: 15),
            goal: Goal(count: 3, open: false)
        )
        _ = app.stores.library.addPractice(to: programID, selection: .dhikr(dhikrID: 16), goal: nil)
        let program = try #require(app.stores.library.programs.first { $0.id == programID })
        app.stores.myWird.add(program.id)
        let entry = try #require(app.stores.myWird.programs.first { $0.program.id == program.id })

        let start = try #require(app.openings.time(of: program, as: entry).period.window).startAt
        await app.reminders.markAsRead(ReminderKey(entryID: entry.id, edge: .start, windowStart: start, shapedBy: []))

        let sitting = try #require(app.openings.reading(program, as: entry)?.sitting)
        for practice in program.practices {
            #expect(sitting[practice.id].isCompleted, "a Practice was left unsaid by Mark as Read")
            #expect(sitting[practice.id].count == practice.goal?.count ?? 0, "a Practice was marked without its count")
        }
    }

    @Test(.needsQuran) func aPassageLongerThanAPrintedPageIsNamedAndAShorterOneStandsWhole() async throws {
        let app = AppModels.bundledPreview(language: .english)
        let program = try #require(
            app.stores.library.programs.first { $0.id.shippedID == 2801 },
            "Before Sleep is not in the corpus"
        )
        app.stores.myWird.add(program.id)
        let entry = try #require(app.stores.myWird.programs.first { $0.program.id == program.id })

        let data = await HeldTexts(corpus: app.corpus, notes: app.stores.notes, openings: app.openings)
            .data(of: [entry])
        let held = try JSONDecoder().decode(HeldOpen.self, from: #require(data[program.id]))
        let texts = Dictionary(uniqueKeysWithValues: zip(program.practices.map(\.selection), held.texts))

        #expect(try app.corpus.reader().mushafExtent(for: .quranAyah(ayahID: 2255))?.lines == 6)
        #expect(texts[.quranAyah(ayahID: 2255)]?.named == nil, "Āyat al-Kursī fills six lines and stands whole")
        #expect(texts[.quranAyah(ayahID: 2255)]?.lines.isEmpty == false)
        #expect(texts[.quranSurah(surahID: 67)]?.named?.sign == 67, "al-Mulk is named and led by its name as printed")
        #expect(texts[.quranSurah(surahID: 67)]?.named?.pages == "Pages 562 to 564")
        #expect(texts[.quranSurah(surahID: 32)]?.named?.sign == 32)
        #expect(held.texts.count == program.practices.count, "a text of the Program went missing")
    }

    @Test func theTextsOfARemindersProgramAreMadeAgainOnlyWhereTheyChanged() async throws {
        let reads = OSAllocatedUnfairLock(initialState: 0)
        let fails = OSAllocatedUnfairLock(initialState: true)
        let corpus = Corpus(language: .english) { language in
            PreviewCorpusReader(language: language, translation: language, readsDhikr: {
                reads.withLock { $0 += 1 }
                if fails.withLock(\.self) {
                    throw CocoaError(.fileReadUnknown)
                }
            })
        }
        let app = AppModels.inMemory(corpus)
        let notes = app.stores.notes
        let note = try #require(notes.create(in: nil, title: "", body: "Be patient.", firstSetNamed: "Notes"))
        var draft = ProgramDraft(in: nil)
        draft.name = "Mine"
        draft.practices = [Practice(adding: .dhikr(dhikrID: 1)), Practice(adding: .note(noteID: note))]
        let id = try #require(app.stores.library.keep(draft, in: Locale(identifier: "en")))
        app.stores.myWird.add(id)
        let texts = HeldTexts(corpus: corpus, notes: notes, openings: app.openings)
        func lines() async throws -> [String] {
            let data = await texts.data(of: app.stores.myWird.programs)[id]
            return try JSONDecoder().decode(HeldOpen.self, from: #require(data)).texts.map {
                $0.failed ?? $0.lines.last?.text ?? ""
            }
        }

        #expect(try await lines() == ["This text didn’t open. The others are there.", "Be patient."])
        fails.withLock { $0 = false }
        let opened = ["Preview translation", "Be patient."]
        #expect(try await lines() == opened, "a text that failed is not tried again")

        let before = reads.withLock(\.self)
        #expect(try await lines() == opened)
        #expect(reads.withLock(\.self) == before, "nothing changed, and the texts were read again")

        notes.update(note, title: "", body: "Be more patient.")
        #expect(try await lines() == [opened[0], "Be more patient."])
    }

    @Test func aQuietReminderStaysQuietWhereTheAppItselfIsOpen() {
        func options(_ level: UNNotificationInterruptionLevel) -> UNNotificationPresentationOptions {
            let content = UNMutableNotificationContent()
            content.interruptionLevel = level
            return ReminderDelegate.options(for: UNNotificationRequest(
                identifier: "reminder",
                content: content,
                trigger: nil
            ))
        }

        #expect(options(.passive) == [.list])
        #expect(options(.active) == [.banner, .list, .sound])
    }
}
