import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

@MainActor
struct HistoryTests {
    private let words = HistoryWords(Locale(identifier: "en"))
    private let today = date(12, 5)

    @Test func aDayIsNamedByHowLongAgoItWas() {
        func heading(_ month: Int, _ day: Int, _ year: Int = 2026) -> [String] {
            let heading = words.heading(of: Self.date(month, day, year), today: today)
            return ([heading.title] + heading.dates).map(plain)
        }
        #expect(heading(12, 5).first == "Today" && heading(12, 5).last == "5 December")
        #expect(heading(12, 4).first == "Yesterday")
        #expect(heading(11, 29).first == "Sunday" && heading(11, 29).count == 3)
        #expect(heading(11, 28).first == "Saturday 28 November" && heading(11, 28).count == 2)
        #expect(heading(10, 31, 2025) == ["Friday 31 October 2025", "9 Jumada I 1447"])
    }

    @Test func whatWasSaidStandsUnderItsDayTheLastSaidFirst() {
        let early = sitting(said: 2, at: today - 3600), late = sitting(said: 2, at: today)
        let old = sitting(said: 1, at: today - 3 * 86400)

        let days = HistoryDay.days(of: [early, old, late])
        #expect(days.map { $0.rows.map(\.sitting.id) } == [[late.id, early.id], [old.id]])
    }

    @Test func aReadingInSharesIsARowForEachOpeningSaidAsWhatWasRead() {
        let openings = [
            PracticeProgress.Opening(openedAt: today - 86400, fromAyahID: 1, throughAyahID: 148, isRead: true),
            PracticeProgress.Opening(openedAt: today, fromAyahID: 149, throughAyahID: 160, isRead: false),
        ]
        let start = today - 5 * 86400
        let month = Sitting(
            id: UUID(), programID: .shipped(1), entryID: nil, openedAt: start, day: start,
            periodStart: start, periodEnd: today + 86400, begunAt: start, endedAt: nil,
            isCarriedOver: false, portion: practices, progress: [practices[0].id: PracticeProgress(
                place: 160,
                openings: openings
            )]
        )

        let days = HistoryDay.days(of: [month])
        #expect(
            days.map { $0.rows.compactMap(\.opening?.openedAt) } == [[today], [today - 86400]],
            "a month kept as one row"
        )
        #expect(plain(words.read(SharePart(title: "Juzʾ 2", pages: nil, isJuzOrHizb: true), at: today))
            .hasPrefix("Read Juzʾ 2 · "))
        #expect(plain(words.read(SharePart(title: "Juzʾ 2", pages: 8, isJuzOrHizb: true), at: today))
            .hasPrefix("Read 8 pages of Juzʾ 2 · "))
        #expect(plain(words.read(SharePart(title: "Juzʾ 2", pages: 1, isJuzOrHizb: true), at: today))
            .hasPrefix("Read 1 page of Juzʾ 2 · "))
    }

    @Test func aRowSaysWhatWasKeptAndNothingThatIsLeft() {
        func line(_ sitting: Sitting, isUntimed: Bool = false, isToday: Bool = false) -> String {
            plain(words.said(sitting, of: program(isUntimed: isUntimed), isToday: isToday, now: today))
        }
        #expect(line(sitting(said: 2, at: today)).hasPrefix("Said · "))
        #expect(line(sitting(said: 2, at: today - 86400), isToday: true).hasPrefix("Said · last night, "))
        #expect(line(sitting(said: 2, at: today - 86400)).hasPrefix("Said · 12"))
        #expect(line(sitting(said: 1, at: today)).hasPrefix("1 Practice said · "))
        #expect(line(sitting(said: 0, at: today)).hasPrefix("Begun · "))
        #expect(line(sitting(said: 1, at: today, isOver: false), isUntimed: true).hasPrefix("Begun · "))
    }

    @Test func aSittingIsKeptUnderTheDayItsTimeBegan() throws {
        // Two hours after Maghrib in Makkah on 19 August: the night of the 20th.
        let night = Date.noonInMakkah + 8 * 3600
        let app = AppModels.bundledPreview(
            at: Coordinate(latitude: 21.4225, longitude: 39.8262),
            now: clock(from: night)
        )
        let program = try #require(app.stores.library.programs.first { $0.id == .shipped(6801) })
        let opening = try #require(app.openings.reading(program, as: nil))
        let begun = app.openings.record(.setCompleted(true), on: program.practices[0].id, in: opening).sitting
        let day = try Calendar.gregorian.dateComponents([.month, .day], from: #require(begun.day))
        #expect(day.month == 8 && day.day == 20)
    }

    private static func date(_ month: Int, _ day: Int, _ year: Int = 2026) -> Date {
        Calendar.gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    private let practices = [1, 2]
        .map { Practice(id: .shipped($0), selection: .dhikr(dhikrID: $0), goal: nil, proof: []) }

    private func program(isUntimed: Bool) -> Program {
        let daily = DailyWindow(
            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0)
        )
        return Program(
            id: .shipped(1), position: 1, name: nil, arabicName: nil,
            schedule: isUntimed ? nil : Schedule(resets: .daily, daily: daily), practices: practices
        )
    }

    private func sitting(said: Int, at instant: Date, isOver: Bool = true) -> Sitting {
        Sitting(
            id: UUID(), programID: .shipped(1), entryID: nil, openedAt: instant, day: instant,
            periodStart: instant, periodEnd: instant, begunAt: instant, endedAt: isOver ? instant : nil,
            isCarriedOver: false, portion: practices,
            progress: Dictionary(uniqueKeysWithValues: practices.prefix(said).map {
                ($0.id, PracticeProgress(isCompleted: true))
            })
        )
    }

    private func plain(_ text: String) -> String {
        text.filter { !("\u{2066}" ... "\u{2069}").contains($0) }.replacing("\u{202F}", with: " ")
    }
}
