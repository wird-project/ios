import Foundation
import Testing
import WirdDomain

struct DaysPresetTests {
    private struct Days {
        let week: [Weekday], days: [Int], months: [HijriMonth]
    }

    /// The days each name stands for: days of the week, days of the Hijri month, Hijri months.
    private let signedOff: [DaysPreset: Days] = [
        .everyDay: Days(week: [], days: [], months: []),
        .fridays: Days(week: [.fri], days: [], months: []),
        .mondaysAndThursdays: Days(week: [.mon, .thu], days: [], months: []),
        .mondays: Days(week: [.mon], days: [], months: []),
        .whiteDays: Days(week: [], days: [13, 14, 15], months: []),
        .shaban: Days(week: [], days: [], months: [.shaban]),
        .ramadan: Days(week: [], days: [], months: [.ramadan]),
        .lastTen: Days(week: [], days: Array(21 ... 30), months: [.ramadan]),
        .oddNights: Days(week: [], days: [21, 23, 25, 27, 29], months: [.ramadan]),
        .night27: Days(week: [], days: [27], months: [.ramadan]),
        .eidAlFitr: Days(week: [], days: [1], months: [.shawwal]),
        .sixOfShawwal: Days(week: [], days: Array(2 ... 30), months: [.shawwal]),
        .firstTenOfDhulHijjah: Days(week: [], days: Array(1 ... 10), months: [.dhuAlHijjah]),
        .firstNineOfDhulHijjah: Days(week: [], days: Array(1 ... 9), months: [.dhuAlHijjah]),
        .arafah: Days(week: [], days: [9], months: [.dhuAlHijjah]),
        .eidAlAdha: Days(week: [], days: [10], months: [.dhuAlHijjah]),
        .tashriq: Days(week: [], days: [11, 12, 13], months: [.dhuAlHijjah]),
        .muharram: Days(week: [], days: [], months: [.muharram]),
        .ashura: Days(week: [], days: [10], months: [.muharram]),
        .tasuaAndAshura: Days(week: [], days: [9, 10], months: [.muharram]),
        .sacredMonths: Days(week: [], days: [], months: [.dhuAlQadah, .dhuAlHijjah, .muharram, .rajab]),
    ]

    @Test func eachPresetSetsTheDaysSignedOffAndReadsBackAsItself() {
        #expect(Set(signedOff.keys) == Set(DaysPreset.allCases))
        for (preset, chosen) in signedOff {
            #expect(preset.weekly ?? [] == chosen.week, "\(preset)")
            #expect(preset.days ?? [] == chosen.days, "\(preset)")
            #expect(preset.months ?? [] == chosen.months, "\(preset)")
            let schedule = Schedule(
                resets: .daily, daily: nil,
                weekly: preset.weekly.map(WeeklyDays.init), monthly: preset.days.map(MonthlyHijriDays.init),
                yearly: preset.months.map(YearlyHijriMonths.init)
            )
            #expect(DaysPreset.allCases.filter { $0.matches(schedule) } == [preset], "\(preset)")
        }
    }

    @Test func aChosenDayEndsTheHoursAtMaghrib() {
        let fajr = AnchoredTime(anchor: .fajr, offsetMinutes: 0)
        let everyDay = Schedule(
            resets: .daily,
            daily: DailyWindow(from: fajr, until: AnchoredTime(anchor: .isha, offsetMinutes: 0))
        )

        let fridays = everyDay.on(.fridays)

        #expect(fridays.weekly?.days == [.fri])
        #expect(fridays.daily == DailyWindow(from: fajr, until: AnchoredTime(anchor: .maghrib, offsetMinutes: 0)))
        #expect(fridays.on(.everyDay).daily == fridays.daily, "every day keeps the hours as they stand")
    }

    @Test func startsOverOffersOnlyTheSpansTheDaysFillAndFallsBackWhenTheyNoLongerDo() {
        let everyDay = Schedule(resets: .daily, daily: nil)

        #expect(everyDay.on(.ramadan).startsOver == [.daily, .weekly, .monthly, .yearly])
        #expect(everyDay.on(.fridays).startsOver == [.daily, .monthly, .yearly])
        #expect(everyDay.on(.arafah).startsOver == [.daily])

        let yearly = everyDay.on(.ramadan).resetting(.yearly)
        #expect(yearly.on(.lastTen).resets == .yearly)
        #expect(yearly.on(.arafah).resets == .daily)
        #expect(yearly.on(.arafah, keepingStart: true).resets == .yearly, "a reading in shares keeps its own")
    }

    @Test func aReadingInSharesAtSetTimesGoesOnFromOneTimeToTheNext() {
        let reading = Practice(
            id: .own(UUID()), selection: .quranSurahRange(startSurahID: 1, count: 114), goal: nil,
            share: Share(amount: 1, unit: .juz), proof: []
        )
        func program(_ schedule: Schedule) -> Program {
            Program(
                id: .own(UUID()),
                position: 0,
                name: nil,
                arabicName: nil,
                schedule: schedule,
                practices: [reading],
                isReading: true
            )
        }
        #expect(program(.fajrToIsha.resetting(.never)).isSound)
        #expect(!program(.fajrToIsha).isSound)
    }
}
