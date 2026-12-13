import Foundation
import Testing
@testable import WirdDomain

/// Which period a sitting belongs to, and what ends it.
struct SittingTests: SittingBench {

    // MARK: - Which period a sitting belongs to

    @Test func aSittingThatStartsOverEachTimeLastsItsWindow() throws {
        let program = Self.program(resets: .daily)
        let instant = try at(19, hour: 9)
        let window = try #require(evaluator.windowsOpen(at: instant, among: [program], context: context).first)
        let period = try evaluator.period(for: program, at: instant, context: context)

        #expect(period.window == window)
        #expect(period.startAt == window.startAt && period.endAt == window.endAt)
    }

    @Test func aWindowsSittingMayBeSaidUntilTheNextOpensAndKeepsItsOwnDay() throws {
        let program = Self.program(resets: .daily)
        let inside = try evaluator.period(for: program, at: try at(19, hour: 9), context: context)
        let atNight = try evaluator.period(for: program, at: try at(19, hour: 23), context: context)
        let nextMorning = try evaluator.period(for: program, at: try at(20, hour: 9), context: context)

        #expect(atNight == inside)
        #expect(nextMorning != inside)

        let late = Sitting(saying: Self.practices, in: atNight, at: try at(19, hour: 23))
        #expect(late.openedAt == inside.window?.startAt)
        #expect(late.belongs(to: inside))
        #expect(!late.belongs(to: nextMorning))
    }

    @Test func aSittingIsKeptUnderTheDayOfItsFirstActUnlessItsWindowHasADay() throws {
        let program = Self.program(resets: .daily)
        let (evening, morning) = (try at(19, hour: 23), try at(20, hour: 3))
        let untimed = Sitting(saying: Self.practices, in: .untimed(program.id), at: evening).begun(at: morning)
        #expect(untimed.openedAt == morning)
        #expect(untimed.begunAt == morning)

        let period = try evaluator.period(for: program, at: evening, context: context)
        let timed = Sitting(saying: Self.practices, in: period, at: evening)
        #expect(timed.begun(at: morning).openedAt == period.window?.startAt)
        #expect(timed.begun(at: morning).id == timed.id)
    }

    @Test func aSittingIsFollowedOnlyOnceItsProgramOpensAgain() throws {
        let program = Self.program(resets: .daily)
        let today = try evaluator.period(for: program, at: try at(19, hour: 9), context: context)
        let atNight = try evaluator.period(for: program, at: try at(19, hour: 23), context: context)
        let tomorrow = try evaluator.period(for: program, at: try at(20, hour: 9), context: context)
        let sitting = Sitting(saying: Self.practices, in: today)

        #expect(!sitting.isFollowed(by: atNight))
        #expect(sitting.isFollowed(by: tomorrow))
        #expect(!Sitting(saying: Self.practices, in: tomorrow).isFollowed(by: today))

        var untimed = Sitting(saying: Self.practices, in: .untimed(program.id))
        #expect(!untimed.isFollowed(by: tomorrow), "counted before the place was known")
        for practice in Self.practices {
            untimed.apply(.setCompleted(true), to: practice.id, over: Self.practices)
        }
        #expect(!untimed.isFollowed(by: .untimed(program.id)), "a finished one stays on the screen")
    }

    @Test func aPeriodWorkedOutAgainAfterATravelIsStillTheSameOne() throws {
        for program in [Self.program(resets: .daily), Self.program(resets: .daily, until: .fajr)] {
            let today = try evaluator.period(for: program, at: try at(19, hour: 9), context: context)
            let dubai = context(Coordinate(latitude: 25.2048, longitude: 55.2708))
            let there = try evaluator.period(for: program, at: try at(19, hour: 9), context: dubai)
            let tomorrow = try evaluator.period(for: program, at: try at(20, hour: 9), context: dubai)
            let sitting = Sitting(saying: Self.practices, in: today)

            #expect(there.startAt != today.startAt)
            #expect(sitting.belongs(to: there))
            #expect(!sitting.belongs(to: tomorrow))
        }
    }

    @Test func theWeekTurnsAtMaghribOnTheReadersDay() throws {
        let program = Self.program(resets: .weekly, weekStart: .wed)
        let wednesday = try at(19, hour: 9)
        let period = try evaluator.period(for: program, at: wednesday, context: context)
        let sixDaysOn = try evaluator.period(for: program, at: try at(25, hour: 9), context: context)
        let aWeekOn = try evaluator.period(for: program, at: try at(26, hour: 9), context: context)

        #expect(try period.startAt == maghrib(on: at(18, hour: 12)))
        #expect(try period.endAt == maghrib(on: at(25, hour: 12)))
        #expect(sixDaysOn.startAt == period.startAt && sixDaysOn.window != period.window)
        #expect(aWeekOn.startAt == period.endAt)
    }

    @Test func theMonthAndTheYearAreHijri() throws {
        let hijri = HijriCalendar.calendar(in: riyadh)
        for (resets, unit) in [(Schedule.Reset.monthly, Calendar.Component.month), (.yearly, .year)] {
            let instant = try at(19, hour: 9)
            let days = try #require(hijri.dateInterval(of: unit, for: instant))
            let period = try #require(
                evaluator.period(for: Self.program(resets: resets), at: instant, context: context)
            )

            #expect(period.startAt == maghrib(on: days.start.addingTimeInterval(-12 * 3600)))
            #expect(period.endAt == maghrib(on: days.end.addingTimeInterval(-12 * 3600)))
        }
    }

    @Test func anUntimedProgramNeedsNoPlace() {
        let untimed = Program(id: .shipped(1001), position: 1, name: nil, arabicName: nil, schedule: nil, practices: [])

        #expect(evaluator.period(for: untimed, at: .now, context: nil).isOpenEnded)
    }

    // MARK: - What ends one

    @Test func anUntimedSittingStaysOpenUntilItIsFinished() {
        let period = ResetPeriod.untimed(.shipped(1001))
        var sitting = Sitting(saying: Self.practices, in: period)

        sitting.apply(.setCompleted(true), to: .shipped(1), over: Self.practices)
        #expect(sitting.endedAt == nil && sitting.belongs(to: period))

        sitting.apply(.setCompleted(true), to: .shipped(2), over: Self.practices)
        #expect(sitting.endedAt != nil && !sitting.belongs(to: period))

        sitting.apply(.setCompleted(false), to: .shipped(2), over: Self.practices)
        #expect(sitting.endedAt == nil && sitting.belongs(to: period), "taking the last mark back opens it again")
    }

    @Test func aTimedSittingThatIsFinishedIsStillItsPeriods() throws {
        let period = try #require(
            evaluator.period(for: Self.program(resets: .daily), at: try at(19, hour: 9), context: context)
        )
        var sitting = Sitting(saying: Self.practices, in: period)
        for practice in Self.practices {
            sitting.apply(.setCompleted(true), to: practice.id, over: Self.practices)
        }

        #expect(sitting.endedAt != nil)
        #expect(sitting.belongs(to: period))
        #expect(sitting.isSaid(over: Self.practices, in: period.window))
    }
}
