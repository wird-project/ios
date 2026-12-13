import Foundation
import Testing
@testable import Wird
import WirdDomain

struct DaysPresetTests {
    @Test func everyPresetButEveryDayStandsInOneGroup() {
        let grouped = DaysPreset.groups.flatMap(\.presets)
        #expect(grouped.count == Set(grouped).count)
        #expect(Set(grouped) == Set(DaysPreset.allCases).subtracting([.everyDay]))
    }

    @Test func customDaysAreSaidWholeWithTheMonthsLast() {
        let english = DayWords(locale: Locale(identifier: "en"))
        let schedule = Schedule(
            resets: .daily, daily: nil, weekly: WeeklyDays(days: [.sun, .mon, .thu, .fri]),
            yearly: YearlyHijriMonths(hijriMonths: [.shaban, .ramadan])
        )
        #expect(english.line(schedule) == "Sundays, Mondays, Thursdays, and Fridays, in Shaʻban and Ramadan")
        let both = Schedule(
            resets: .daily,
            daily: nil,
            weekly: WeeklyDays(days: [.mon]),
            monthly: MonthlyHijriDays(hijriDays: [13])
        )
        #expect(english.line(both) == "Mondays, 13th")
    }
}
