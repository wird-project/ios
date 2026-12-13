import Foundation
import Testing
@testable import WirdDomain

/// Which time a reading belongs to, from every door and with or without a place.
struct ReadingTimeTests {
    private let evaluator = ScheduleEvaluator()
    /// A place that keeps this computer's time, so that the calendar's day is the place's.
    private let context = EvaluationContext(
        coordinate: Coordinate(latitude: 21, longitude: Double(TimeZone.current.secondsFromGMT()) / 240),
        parameters: .neutral, timeZone: .current
    )
    private let program = Program(
        id: .shipped(1), position: 1, name: nil, arabicName: nil,
        schedule: Schedule(resets: .daily, daily: DailyWindow(
            from: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0), until: AnchoredTime(anchor: .asr, offsetMinutes: 0)
        )),
        practices: []
    )

    @Test func whatIsOpenIsReadInItsTimeFromEveryDoor() throws {
        let window = try window(0)
        for door in [ReadingDoor.program, .coming, .reminder(window.startAt)] {
            let time = time(from: door, at: window.startAt + 60)
            #expect(time.period.window == window && !time.isEarly)
        }
    }

    @Test func beforeItsTimeItGoesOnWithTheLastOnlyWhereThatWasLeftHalfSaid() throws {
        let (last, next) = try (window(0), window(1))
        let before = next.startAt - 60

        #expect(time(from: .program, at: before, isHalfSaid: true) == ReadingTime(
            period: period(of: last),
            isEarly: false
        ))
        #expect(time(from: .program, at: before, isHalfSaid: false).isEarly)
        #expect(time(from: .coming, at: before, isHalfSaid: true).isEarly)
    }

    @Test func aReminderStandsForItsOwnTimeFromTheMomentThatBegins() throws {
        let (last, next) = try (window(0), window(1))

        let before = time(from: .reminder(next.startAt), at: next.startAt - 60, isHalfSaid: true)
        #expect(before.isEarly)

        let inIt = time(from: .reminder(next.startAt), at: next.startAt)
        #expect(inIt.period.window == next && !inIt.isEarly)

        let aDayLate = time(from: .reminder(last.startAt), at: next.startAt + 60)
        #expect(aDayLate.period.window == last && !aDayLate.isEarly)
    }

    @Test func aReminderOfHoursThatMovedStandsForTheSameDay() throws {
        let last = try window(0)
        let moved = time(from: .reminder(last.startAt - 2 * 3600), at: last.startAt + 60)

        #expect(moved.period.window == last && !moved.isEarly)
    }

    @Test func withNoTimeNothingIsEarly() {
        let untimed = Program(id: .shipped(2), position: 1, name: nil, arabicName: nil, schedule: nil, practices: [])
        for door in [ReadingDoor.program, .coming, .reminder(.now)] {
            let time = evaluator.readingTime(of: untimed, from: door, at: .now, context: context) { _ in false }
            #expect(time == ReadingTime(period: .untimed(untimed.id), isEarly: false))
        }
    }

    // MARK: - With no place

    @Test func withNoPlaceADayIsTheDateAndNothingIsEarly() {
        let midnight = Calendar.current.startOfDay(for: .now)
        let (first, last) = (midnight, midnight + 23 * 3600)

        for door in [ReadingDoor.program, .coming] {
            let (morning, night) = (
                time(from: door, at: first, isNowhere: true),
                time(from: door, at: last, isNowhere: true)
            )
            #expect(morning == night && !morning.isEarly)
            let yesterday = time(from: door, at: midnight - 60, isNowhere: true)
            #expect(!Sitting(saying: [], in: yesterday.period).belongs(to: morning.period))
        }
        let late = time(from: .reminder(midnight - 3600), at: last, isNowhere: true)
        #expect(late == time(from: .program, at: midnight - 3600, isNowhere: true))
    }

    @Test(arguments: PrayerAnchor.allCases)
    func whatWasSaidWithNoPlaceIsFoundLater(anchor: PrayerAnchor) throws {
        let hours = DailyWindow(
            from: AnchoredTime(anchor: anchor, offsetMinutes: 0), until: AnchoredTime(anchor: anchor, offsetMinutes: 0)
        )
        for schedule in [
            Schedule(resets: .daily, daily: hours),
            Schedule(resets: .weekly, daily: hours, weekly: WeeklyDays(days: [.fri])),
            Schedule(resets: .monthly, daily: hours),
        ] {
            let program = Program(
                id: .shipped(3), position: 1, name: nil, arabicName: nil, schedule: schedule, practices: []
            )
            let start = try #require(evaluator.period(for: program, at: .now, context: context).window).startAt
            let evening = start + 60
            let placed = evaluator.period(for: program, at: evening, context: context)
            let opensAtNight = anchor.isInTheNight || anchor == .maghrib
            let unplaced = evaluator.period(
                for: program, at: opensAtNight && schedule.selectsDays ? start + 12 * 3600 : evening, context: nil
            )

            #expect(
                Sitting(saying: [], in: unplaced).belongs(to: placed),
                "\(anchor.rawValue), \(schedule.resets.rawValue)"
            )
        }
    }

    // MARK: - Fixtures

    private func time(
        from door: ReadingDoor, at instant: Date, isHalfSaid: Bool = false, isNowhere: Bool = false
    ) -> ReadingTime {
        evaluator.readingTime(of: program, from: door, at: instant, context: isNowhere ? nil : context) { _ in
            isHalfSaid
        }
    }

    private func window(_ days: Int) throws -> ScheduleWindow {
        let noon = try #require(Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: .now))
        return try #require(
            evaluator.period(for: program, at: noon + Double(days * 86400), context: context).window
        )
    }

    private func period(of window: ScheduleWindow) -> ResetPeriod {
        evaluator.period(for: program, at: window.startAt, context: context)
    }
}
