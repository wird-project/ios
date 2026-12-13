import Testing
import WirdDomain

struct DailyWindowTests {
    private func hours(
        _ from: PrayerAnchor, _ start: Int = 0, until last: PrayerAnchor = .maghrib, _ end: Int = 0
    ) -> DailyWindow {
        DailyWindow(
            from: AnchoredTime(anchor: from, offsetMinutes: start), until: AnchoredTime(
                anchor: last,
                offsetMinutes: end
            )
        )
    }

    @Test func inAChosenDayAnEndGoesNoLaterThanMaghrib() {
        #expect(hours(.fajr).prayers(for: \.until, keepsToItsDay: true) == [.sunrise, .dhuhr, .asr, .maghrib])
        #expect(hours(.fajr).minutes(for: \.until, keepsToItsDay: true) == -180 ... 0)
        #expect(hours(.fajr, until: .asr).minutes(for: \.until, keepsToItsDay: true) == -180 ... 180)
        #expect(hours(.fajr).minutes(for: \.from, keepsToItsDay: true) == -180 ... 180)
    }

    @Test func everyDayAnEndStandsAnywhere() {
        #expect(hours(.asr).prayers(for: \.until, keepsToItsDay: false) == PrayerAnchor.allCases)
        #expect(hours(.asr).minutes(for: \.until, keepsToItsDay: false) == -180 ... 180)
    }

    /// From 1 to 4 minutes before Maghrib, five minutes on would be past it, and a range may not run backwards.
    @Test(arguments: -10 ... -1) func aStartJustBeforeMaghribLeavesAnEndAfterIt(minutes: Int) {
        let range = hours(.maghrib, minutes).minutes(for: \.until, keepsToItsDay: true)
        #expect(range.upperBound == 0)
        #expect(range.lowerBound > minutes)
    }

    @Test func hoursThatNoLongerFitEndAtMaghrib() {
        #expect(hours(.asr, until: .dhuhr).fitted(keepsToItsDay: true) == hours(.asr))
        #expect(hours(.maghrib, -30, until: .maghrib, -40).fitted(keepsToItsDay: true) == hours(.maghrib, -30))
        #expect(hours(.fajr, until: .isha).fitted(keepsToItsDay: false) == hours(.fajr, until: .isha))
        #expect(DailyWindow.allDay == hours(.maghrib))
    }
}
