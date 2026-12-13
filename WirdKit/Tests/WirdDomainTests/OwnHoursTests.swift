import Foundation
import Testing
@testable import WirdDomain

/// The reader's own hours, inside the day the Program chose.
struct OwnHoursTests: ScheduleBench {
    @Test func hoursOfTheReadersOwnStayInsideTheDayTheProgramChose() throws {
        let friday = Self.allDay(id: 9001, weekly: WeeklyDays(days: [.fri]))
        let thursday = try #require(prayerDay(daysFromFixture: 1)), next = try #require(prayerDay(daysFromFixture: 2))
        func hours(
            _ from: PrayerAnchor,
            _ minutes: Int,
            _ end: PrayerAnchor,
            _ endMinutes: Int
        ) throws -> ScheduleWindow {
            try ownWindow(of: friday, Self.hours(from, minutes, end, endMinutes))
        }

        let night = try hours(.isha, 30, .fajr, 0)
        #expect(night.startAt == thursday.isha + 30 * 60 && night.endAt == next.fajr)

        let lastHour = try hours(.maghrib, -60, .maghrib, 0)
        #expect(lastHour.startAt == next.maghrib - 60 * 60 && lastHour.endAt == next.maghrib)

        let evening = try hours(.maghrib, 0, .isha, 0)
        #expect(evening.startAt == thursday.maghrib && evening.endAt == thursday.isha)

        let cut = try hours(.dhuhr, 0, .asr, 180 + 60)
        #expect(cut.startAt == next.dhuhr && cut.endAt == next.maghrib)
        #expect(cut.hours == Self.hours(.dhuhr, 0, .maghrib, 0))
    }

    @Test(arguments: [
        hours(.asr, 180, .maghrib, 0), hours(.isha, -100, .fajr, 0), hours(.dhuhr, 120, .asr, -120),
    ])
    func hoursThatLeaveTheDayTheProgramChoseGiveWayToTheProgramsOwn(_ own: DailyWindow) throws {
        let friday = Self.allDay(id: 9001, weekly: WeeklyDays(days: [.fri]))
        let thursday = try #require(prayerDay(daysFromFixture: 1)), next = try #require(prayerDay(daysFromFixture: 2))
        let window = try ownWindow(of: friday, own)

        #expect(window.startAt == thursday.maghrib && window.endAt == next.maghrib)
        #expect(window.hours == friday.schedule?.hours)
    }

    @Test func hoursThatWouldRunOnIntoTheNextDayGiveWayToTheProgramsOwn() throws {
        let morning = Self.program(id: 2701, position: 1, from: .fajr, until: .dhuhr)
        let day = try #require(prayerDay(daysFromFixture: 1))
        func window(_ own: DailyWindow) throws -> ScheduleWindow {
            let entry = MyWirdEntry(entry: Entry(programID: morning.id, position: 0, time: own), program: morning)
            return try #require(evaluator.windowsOpen(at: day.fajr + 4 * 3600, among: [entry], context: context).first)
        }

        let late = try window(Self.hours(.fajr, 180, .sunrise, 0))
        #expect(late.startAt == day.fajr && late.endAt == day.dhuhr && late.hours == morning.schedule?.hours)

        let fits = try window(Self.hours(.fajr, 60, .dhuhr, -30))
        #expect(fits.startAt == day.fajr + 60 * 60 && fits.endAt == day.dhuhr - 30 * 60)

        let overnight = try window(Self.hours(.isha, 0, .dhuhr, 0))
        #expect(try overnight.startAt == anchors().isha && overnight.endAt == day.dhuhr)
    }

    @Test func hoursInOneDayEndAfterTheyBegin() {
        func ends(_ anchor: PrayerAnchor, _ minutes: Int = 0) -> [PrayerAnchor] {
            AnchoredTime(anchor: anchor, offsetMinutes: minutes).endsInItsDay
        }
        #expect(ends(.dhuhr) == [.asr, .maghrib])
        #expect(ends(.asr) == [.maghrib])
        #expect(ends(.maghrib) == Array(PrayerAnchor.throughTheDay.dropFirst()) + [.maghrib])
        #expect(ends(.maghrib, -5) == [.maghrib])
    }

    @Test func aDayTurnsAtMaghribAndAtMidnightWhereNoPlaceIsKnown() throws {
        let maghrib = try anchors().maghrib
        let noon = startOfFixtureDay() + 12 * 3600

        #expect(evaluator.day(of: maghrib - 60, context: context) == noon)
        #expect(evaluator.day(of: maghrib, context: context) == noon + 86400)
        #expect(Calendar.autoupdatingCurrent.isDate(evaluator.day(of: maghrib, context: nil), inSameDayAs: maghrib))
    }
}
