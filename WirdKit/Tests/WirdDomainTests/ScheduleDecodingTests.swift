import Foundation
import Testing
@testable import WirdDomain

struct ScheduleDecodingTests {
    private func decode(_ json: String) throws -> Schedule {
        try JSONDecoder().decode(Schedule.self, from: Data(json.utf8))
    }

    @Test func allFourSectionsSurvive() throws {
        let schedule = try decode("""
        {
          "resets": "weekly",
          "daily": {
            "from": { "anchor": "fajr", "offset_minutes": 5 },
            "to": { "anchor": "sunrise", "offset_minutes": -10 }
          },
          "weekly": { "days": ["fri", "sat"] },
          "monthly": { "hijri_days": [13, 14, 15] },
          "yearly": { "hijri_months": ["ramadan", "dhu_al_hijjah"] }
        }
        """)

        #expect(schedule.resets == .weekly)
        #expect(schedule.daily?.from == AnchoredTime(anchor: .fajr, offsetMinutes: 5))
        #expect(schedule.daily?.until == AnchoredTime(anchor: .sunrise, offsetMinutes: -10))
        #expect(schedule.weekly?.days == [.fri, .sat])
        #expect(schedule.monthly?.hijriDays == [13, 14, 15])
        #expect(schedule.yearly?.hijriMonths == [.ramadan, .dhuAlHijjah])
    }

    @Test func everyWeekdayAndHijriMonthSpellingRoundTrips() throws {
        let weekdays = Weekday.allCases.map(\.rawValue)
        #expect(weekdays == ["mon", "tue", "wed", "thu", "fri", "sat", "sun"])

        let months = HijriMonth.allCases.map(\.rawValue)
        #expect(months == [
            "muharram", "safar", "rabi_al_awwal", "rabi_al_thani", "jumada_al_awwal",
            "jumada_al_thani", "rajab", "shaban", "ramadan", "shawwal", "dhu_al_qadah",
            "dhu_al_hijjah",
        ])

        let schedule = try decode("""
        {
          "resets": "yearly",
          "weekly": { "days": \(String(data: try JSONEncoder().encode(weekdays), encoding: .utf8)!) },
          "yearly": { "hijri_months": \(String(data: try JSONEncoder().encode(months), encoding: .utf8)!) }
        }
        """)

        #expect(schedule.weekly?.days == Weekday.allCases)
        #expect(schedule.yearly?.hijriMonths == HijriMonth.allCases)
    }

    @Test func calendarNumbersMatchTheCalendarsTheyAreReadFrom() {
        #expect(Weekday.sun.calendarValue == 1)
        #expect(Weekday.fri.calendarValue == 6)
        #expect(Weekday.allCases.map(\.calendarValue).sorted() == Array(1 ... 7))

        #expect(HijriMonth.muharram.calendarValue == 1)
        #expect(HijriMonth.ramadan.calendarValue == 9)
        #expect(HijriMonth.allCases.map(\.calendarValue) == Array(1 ... 12))
    }
}
