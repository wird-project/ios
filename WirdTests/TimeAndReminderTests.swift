import SwiftUI
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

@MainActor
struct TimeAndReminderTests {
    private let words = TimeWords(Locale(identifier: "en"))
    private let friday = HijriDay(day: Date(timeIntervalSince1970: 1_796_385_600), locale: Locale(identifier: "en"))

    @Test func aTimeIsSaidFromItsPrayer() {
        #expect(plain(words.value(time(.sunrise, 0))) == "Sunrise")
        #expect(plain(words.value(time(.sunrise, 20))) == "20 min after Sunrise")
        #expect(plain(words.inSentence(time(.sunrise, 0))) == "sunrise")
        #expect(plain(words.arrival(time(.fajr, 0))) == "at Fajr")
        #expect(plain(words.arrival(time(.lastThirdOfNight, -5))) == "5 min before the last third of the night")
        #expect([-5, 0, 5].map { plain(words.offset($0)) } == ["5 min before", "On Time", "5 min after"])
    }

    @Test func aReminderIsSaidFromThePrayerOrFromTheReadersOwnTime() {
        let set = DailyWindow(from: time(.fajr, 0), until: time(.dhuhr, 0))
        #expect(plain(words.first(0, of: set)) == "On time, at Fajr")
        #expect(plain(words.first(-15, of: set)) == "15 min before Fajr")
        #expect(plain(words.second(-30, of: set)) == "30 min before Dhuhr")

        let own = DailyWindow(from: time(.fajr, 20), until: time(.dhuhr, -10))
        #expect(plain(words.first(0, of: own)) == "On time, 20 min after Fajr")
        #expect(plain(words.first(-15, of: own)) == "15 min before it begins")
        #expect(plain(words.second(-30, of: own)) == "30 min before it ends")
    }

    @Test func theLineUnderTheReminderSaysWhenItArrives() {
        func line(_ reminder: Reminder, _ schedule: Schedule, canArrive: Bool = true) -> String {
            plain(words.arrives(reminder, at: schedule, next: friday, canArrive: canArrive))
        }
        let every = Schedule(resets: .daily, daily: DailyWindow(from: time(.fajr, 20), until: time(.dhuhr, 0)))
        #expect(line(Reminder(), every) == "Turn one on to be reminded.")
        #expect(line(Reminder(first: -15), every).hasPrefix("The reminder arrives 5 min after Fajr. "))
        #expect(line(Reminder(first: -20, second: -30), every)
            .hasPrefix("The reminder arrives at Fajr, and again 30 min before Dhuhr. "))
        #expect(line(Reminder(second: -30), every, canArrive: false)
            .hasPrefix("After that, the reminder arrives 30 min before Dhuhr. "))

        let weekly = Schedule(resets: .daily, daily: nil, weekly: WeeklyDays(days: [.fri]))
        #expect(line(Reminder(first: 0), weekly).hasPrefix("The reminder arrives at Maghrib, on Thursday. "))
        #expect(line(Reminder(second: -30), weekly)
            .hasPrefix("The reminder arrives 30 min before Maghrib, on Friday. "))
        let lastHour = weekly.at(DailyWindow(from: time(.maghrib, -60), until: time(.maghrib, 0)))
        #expect(line(Reminder(first: 0), lastHour)
            .hasPrefix("The reminder arrives 60 min before Maghrib, on Friday. "))
    }
}

extension OnScreen {
    @MainActor
    struct TimeAndReminderVoiceOverTests {
        @Test func voiceOverStopsOnceAtEachTimeAndMovesIt() async throws {
            let app = AppModels.bundledPreview(language: .english)
            app.stores.myWird.add(.shipped(2701))
            var morning = try #require(app.stores.myWird.programs.first)
            morning.entry.time = DailyWindow(from: time(.fajr, 20), until: time(.dhuhr, 0))
            morning.entry.reminder = Reminder(first: 55)
            app.stores.myWird.keepTimeAndReminder(of: [morning])

            try await Screen.show(TimeAndReminderSheet(entry: morning), in: app) { screen in
                @MainActor func stop(_ label: String) async throws -> NSObject {
                    try await screen.stop { plain($0.accessibilityLabel ?? "").hasPrefix(label) }
                }
                // The time that is moved, once it says `words`.
                @MainActor func moved(_ words: String) async throws -> NSObject {
                    try await screen.stop {
                        $0.accessibilityTraits.contains(.adjustable) && plain($0.accessibilityValue ?? "") == words
                    }
                }

                try await screen.stop("First reminder")
                let name = try await stop("Morning").accessibilityLabel
                #expect(plain(name ?? "") == "Morning, Every day, From Fajr until Dhuhr")
                let from = try await stop("From, 20 min after Fajr")
                #expect(from.accessibilityExpandedStatus == .collapsed)

                try await moved("55 min after it begins").accessibilityIncrement()
                try await moved("60 min after it begins, the latest").accessibilityIncrement()
                _ = try await moved("60 min after it begins, the latest")
                #expect(app.stores.myWird.entries.first?.reminder == Reminder(first: 60))

                screen.scrollToEnd()
                _ = try await stop("From, 20 min after Fajr").accessibilityActivate()
                _ = try await stop("Starting Point")
                let open = try await stop("From, 20 min after Fajr")
                #expect(open.accessibilityExpandedStatus == .expanded)
            }
        }
    }
}

private func time(_ prayer: PrayerAnchor, _ minutes: Int) -> AnchoredTime {
    AnchoredTime(anchor: prayer, offsetMinutes: minutes)
}

/// Without the marks that keep an Arabic name apart, and with plain spaces.
private func plain(_ words: String) -> String {
    words.filter { !"\u{2068}\u{2069}".contains($0) }.replacing("\u{A0}", with: " ")
}
