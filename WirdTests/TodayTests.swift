import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What stands on Today, where, and what its cards say.
@MainActor
struct TodayTests {
    private let english = Locale(identifier: "en")

    private func app(_ programs: [Int], at location: Coordinate? = AppModels.previewCoordinate) -> AppModels {
        let app = AppModels.bundledPreview(language: .english, at: location) { .noonInMakkah }
        programs.forEach { app.stores.myWird.add(.shipped($0)) }
        return app
    }

    private func programs(_ cards: [ProgramCard]) -> [Int?] {
        cards.map(\.program.id.shippedID)
    }

    private func programs(_ rows: [Today.Row]) -> [Int?] {
        rows.map(\.entry.program.id.shippedID)
    }

    @Test func eachProgramStandsOnceUnderItsTime() {
        let app = app([2702, 2701, 1001, 11901])
        let today = app.openings.today(at: .noonInMakkah)

        #expect(programs(today.atHand) == [1001])
        #expect(today.hasPlace && !today.isEmpty && today.arrived == nil)
        let standing = programs(today.open) + programs(today.begunOrAllDay) + today.parts.flatMap { programs($0.rows) }
            + today.later.flatMap { programs($0.rows) }
        #expect(Set(standing) == [2701, 2702, 11901])
        #expect(standing.contains(2702), "the evening is to come")
        #expect(today.parts.allSatisfy { !$0.rows.isEmpty } && today.parts.first?.beginsDay == false)
        #expect(Set(today.parts.map(\.id)).count == today.parts.count)
    }

    @Test func aProgramBegunLeavesWhatIsAtHandAndAnOpenOneIsSaid() throws {
        let app = app([1001])
        let entry = try #require(app.stores.myWird.programs.first)
        let opening = try #require(app.openings.reading(entry.program, as: entry))
        app.openings.record(.setCompleted(true), on: entry.program.practices[0].id, in: opening)
        guard entry.program.practices.count > 1 else { return }

        let today = app.openings.today(at: .noonInMakkah)
        #expect(today.atHand.isEmpty && programs(today.begunOrAllDay) == [1001])
        let card = try #require(today.begunOrAllDay.first)
        #expect(plain(app.openings.line(card, in: english)).hasPrefix("Continue · Practice 2 of"))
    }

    @Test func theProgramOfATouchedReminderStandsFirst() throws {
        let app = app([2701, 2702])
        let evening = try #require(app.stores.myWird.programs.last)
        let window = try #require(app.openings.today(at: .noonInMakkah).parts.flatMap(\.rows)
            .first { $0.entry.id == evening.id }?.window)
        let key = ReminderKey(entryID: evening.id, edge: .start, windowStart: window.startAt, shapedBy: [])
        let reminder = ReminderArrival(key, marks: false)

        let before = app.openings.today(at: .noonInMakkah, arriving: reminder)
        #expect(before.arrived?.entry.id == evening.id)
        #expect(!before.parts.flatMap(\.rows).contains { $0.entry.id == evening.id }, "it stands twice")

        let after = app.openings.today(at: window.startAt + 60, arriving: reminder)
        #expect(after.arrived == nil && after.open.first?.id == evening.id)
    }

    @Test func withNoPlaceEachStandsUnderItsPrayerAndSaysHowFarItIsSaid() throws {
        let app = app([2502, 1001, 11901], at: nil)
        let today = app.openings.today(at: .noonInMakkah)
        #expect(!today.hasPlace && today.open.isEmpty && programs(today.atHand) == [1001])
        let row = try #require(today.parts.flatMap(\.rows).first { $0.entry.program.id == .shipped(2502) })
        #expect(row.window == nil && row.card == nil)
        #expect(today.later.contains { programs($0.rows) == [11901] })

        let opening = try #require(app.openings.reading(row.entry.program, as: row.entry))
        app.openings.record(.setCompleted(true), on: row.entry.program.practices[0].id, in: opening)
        let after = app.openings.today(at: .noonInMakkah).parts.flatMap(\.rows).first { $0.id == row.id }
        #expect(after?.card != nil, "a Program begun does not say so")
    }

    // MARK: - A reading of the Qurʾān

    @Test(.needsQuran) func aReadingIsReadAndNotSaidAndItsCardNamesItsPart() throws {
        let app = app([])
        let shared = try reading(.quranSurahRange(startSurahID: 1, count: 114), Share(amount: 1, unit: .juz), in: app)
        let whole = try reading(.quranSurah(surahID: 67), nil, in: app)

        var cards = app.openings.today(at: .noonInMakkah).open
        func card(_ entry: MyWirdEntry) throws -> ProgramCard {
            try #require(cards.first { $0.id == entry.id })
        }
        #expect(try app.openings.holding(card(shared), in: english) == "Juzʾ 1")
        #expect(try app.openings.line(card(shared), in: english) == "Read · Juzʾ 1")
        #expect(try app.openings.holding(card(whole), in: english) == "30 āyāt")
        #expect(try app.openings.line(card(whole), in: english) == "30 āyāt")

        _ = app.openings.markAsRead(shared.program, as: shared, in: english)
        cards = app.openings.today(at: .noonInMakkah).open
        #expect(try card(shared).isSaid && card(shared).share == 1)
        #expect(try app.openings.done(card(shared), in: english) == "Read")
        #expect(try app.openings.holding(card(shared), in: english) == "Juzʾ 1", "it names what is next, and not read")
    }

    private func reading(_ selection: Selection, _ share: Share?, in app: AppModels) throws -> MyWirdEntry {
        var practice = Practice(adding: selection)
        practice.share = share
        var draft = ProgramDraft(in: nil, holding: [practice], isReading: true)
        draft.schedule = Schedule(resets: share == nil ? .daily : .never, daily: DailyWindow(
            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .isha, offsetMinutes: 0)
        ))
        let id = try #require(app.stores.library.keep(draft, in: english))
        if !app.stores.myWird.entries.contains(where: { $0.programID == id }) {
            app.stores.myWird.add(id)
        }
        return try #require(app.stores.myWird.programs.first { $0.program.id == id })
    }

    /// Without the marks that keep a name apart.
    private func plain(_ words: String) -> String {
        words.filter { !("\u{2066}" ... "\u{2069}").contains($0) }
    }
}
