import Foundation
import Testing
import UserNotifications
@testable import Wird
import WirdDomain
import WirdStore

@MainActor
struct NotificationSchedulerTests {

    // MARK: - The budget, and the order it is spent in

    @Test func theFillStopsAtTheBudgetHoweverManyProgramsRemind() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 9))
        bench.remindEvery()

        await bench.rebuild()

        #expect(
            bench.center.requests.count == ReminderPlanner.budget,
            """
            nine Programs firing twice a day over \(ReminderPlanner.horizonDays) days offer far more fires \
            than iOS holds, and \(bench.center.requests.count) reached it — an `add` past 64 fails without \
            an error, so the surplus would vanish rather than queue
            """
        )
    }

    @Test func theBudgetIsSpentSoonestFirstAcrossEveryProgramThatReminds() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 3))
        bench.remindEvery()

        await bench.rebuild()

        let fired = bench.fireDates()
        var checked = 0
        for (earlier, later) in zip(fired, fired.dropFirst()) {
            #expect(
                earlier <= later,
                "a later fire was placed before an earlier one, so the near ones are the ones lost to the budget"
            )
            checked += 1
        }

        #expect(checked > 10, "the sweep compared \(checked) pairs — an empty sweep passes every assertion in it")
        #expect(
            Set(bench.center.requests.map(\.content.threadIdentifier)).count == 3,
            "a chronological fill draws on every Program that reminds, not on the first one until the budget is gone"
        )
    }

    // MARK: - A Program with no set time

    @Test func anUntimedProgramPlacesNoReminderEvenWithOneSet() async throws {
        let untimed = Program(id: .shipped(900), position: 1, name: nil, arabicName: nil, schedule: nil, practices: [])
        let bench = try Bench(programs: [Bench.wholeDay(id: 100, position: 0), untimed])
        bench.remindEvery()

        await bench.rebuild()

        let reminding = Set(bench.center.requests.compactMap { ReminderKey(identifier: $0.identifier)?.entryID })
        let row = try #require(bench.stores.myWird.entries.first { $0.programID == untimed.id }?.id)
        #expect(!reminding.isEmpty, "the scheduled Program placed nothing either, so the absence below proves nothing")
        #expect(!reminding.contains(row), "an untimed Program placed a reminder at a time invented for it")
    }

    // MARK: - Rebuilding twice

    @Test func aSecondRebuildOfTheSameStateAddsNothingAndRemovesNothing() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 2))
        bench.remindEvery()

        await bench.rebuild()
        let first = Set(bench.center.requests.map(\.identifier))
        let accepted = bench.center.accepted

        await bench.rebuild()

        #expect(!first.isEmpty, "the first rebuild placed nothing, so the second one repeating it proves nothing")
        #expect(
            Set(bench.center.requests.map(\.identifier)) == first,
            "the second rebuild filed the same fires under different identifiers, which double-fires them"
        )
        #expect(
            bench.center.accepted == accepted,
            "the second rebuild handed iOS \(bench.center.accepted - accepted) request(s) it had already accepted"
        )
        #expect(bench.center.removed.isEmpty, "a rebuild that changes nothing must not churn what iOS already holds")
    }

    @Test func aQuickRunOfChangesLeavesOnlyTheLastOnesReminders() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        for minutes in stride(from: 0, through: 15, by: 5) {
            bench.remindEvery(Reminder(first: minutes, second: -5))
            let accepted = bench.center.accepted
            bench.startRebuild()
            while bench.center.accepted == accepted {
                await Task.yield()
            }
        }
        await bench.rebuild()
        let left = Set(bench.center.requests.map(\.identifier))

        let fresh = Bench(over: bench.stores)
        await fresh.rebuild()
        #expect(left == Set(fresh.center.requests.map(\.identifier)))
    }

    // MARK: - Completion

    @Test func completingTheSittingCancelsWhatIsStillPendingForThatWindow() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        bench.remindEvery()
        let open = try #require(bench.openWindowStart, "no window was open at the fixture's instant")
        await bench.rebuild()

        #expect(
            bench.remindsAboutTheWindow(startingAt: open, edge: .end),
            "the open window owed no end fire to begin with, so cancelling one proves nothing"
        )

        bench.completeTheOpenSitting()
        await bench.rebuild()

        #expect(
            !bench.remindsAboutTheWindow(startingAt: open, edge: .end),
            """
            the fire for a window whose sitting is complete stayed pending; iOS gives no hook at \
            delivery, so a request left standing is a reminder that arrives after the reading is finished
            """
        )
    }

    @Test func aProgramWithNoCountsIsSaidLikeAnyOther() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0, goals: false)])
        bench.remindEvery()
        let open = try #require(bench.openWindowStart, "no window was open at the fixture's instant")

        bench.completeTheOpenSitting()
        await bench.rebuild()

        #expect(!bench.remindsAboutTheWindow(startingAt: open, edge: .end))
    }

    @Test func aReaderWhoAskedToBeRemindedAnywayIs() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        bench.remindEvery(Reminder(second: -5, skipsIfRead: false))
        let open = try #require(bench.openWindowStart, "no window was open at the fixture's instant")

        bench.completeTheOpenSitting()
        await bench.rebuild()

        #expect(bench.remindsAboutTheWindow(startingAt: open, edge: .end))
    }

    @Test func twoEntriesOfOneProgramRemindAtTheirOwnHours() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        let second = bench.stores.myWird.add(.shipped(1))
        let (isha, fajr) = (PrayerAnchor.isha, PrayerAnchor.fajr)
        let night = DailyWindow(
            from: AnchoredTime(anchor: isha, offsetMinutes: 0), until: AnchoredTime(anchor: fajr, offsetMinutes: 0)
        )
        bench.stores.myWird.keepTimeAndReminder(of: bench.stores.myWird.programs.suffix(1).map { entry in
            var entry = entry
            entry.entry.time = night
            return entry
        })
        bench.remindEvery(Reminder(first: 0))
        await bench.rebuild()

        let keys = bench.center.requests.compactMap { ReminderKey(identifier: $0.identifier) }
        let starts = Dictionary(grouping: keys, by: \.entryID).mapValues { Set($0.map(\.windowStart)) }
        let own = try #require(starts[second.id])
        let programs = try #require(starts.first { $0.key != second.id }?.value)
        #expect(own.isDisjoint(with: programs))
    }

    // MARK: - No coordinate

    @Test func noCoordinateLeavesIOSHoldingNothing() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 2))
        bench.remindEvery()
        await bench.rebuild()
        #expect(!bench.center.requests.isEmpty, "nothing was pending to begin with, so losing it proves nothing")

        bench.context = nil
        await bench.rebuild()

        #expect(
            bench.center.requests.isEmpty,
            "prayer anchors have no times without a fix, so a reminder placed against one would name an invented hour"
        )
        #expect(bench.scheduler.horizon == nil, "Settings would state a horizon the app cannot reach")
    }

    // MARK: - The reader changes language

    @Test func changingTheAppLanguageInvalidatesEveryReminderAlreadyPlaced() async throws {
        let bench = try Bench(programs: Bench.everyHour(count: 2))
        bench.remindEvery()
        await bench.rebuild()

        let english = bench.center.requests
        bench.language = .arabic
        await bench.rebuild()
        let arabic = bench.center.requests

        #expect(!english.isEmpty, "nothing was placed in English, so nothing could go stale in Arabic")
        #expect(
            Set(arabic.map(\.identifier)).isDisjoint(with: english.map(\.identifier)),
            "the identifiers survived the language change, so a rebuild diffing on them leaves the old words standing"
        )

        var checked = 0
        for (before, after) in zip(english, arabic) {
            #expect(before.content.body != after.content.body, "the body is still the language the reader left")
            checked += 1
        }
        #expect(checked > 1, "the sweep read \(checked) pairs — an empty sweep passes every assertion in it")
    }

    @Test func theBannerReadsWhollyInTheReadersLanguageWhicheverShapeThePhraseTakes() async throws {
        var checked = 0

        for reminder in Reminder.everyPhraseShape {
            let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
            bench.remindEvery(reminder)
            bench.language = .arabic
            await bench.rebuild()

            for request in bench.center.requests {
                let readsInEnglish = request.content.body.contains(where: \.isLatinLetter)
                #expect(
                    !readsInEnglish,
                    """
                    an Arabic banner reads '\(request.content.body)'. A key the catalog does not hold falls \
                    back to the developer's own words with the arguments filled in, so half the sentence \
                    resolves and half does not — which reads correct in English and shows only from Arabic
                    """
                )
                checked += 1
            }
        }

        #expect(checked > 10, "the sweep read \(checked) banners — an empty sweep passes every assertion in it")
    }

    @Test func theBannerSaysWhatMyWirdSaysAndTheLastOneSetSaysItIsTheLast() async throws {
        let before = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        before.remindEvery(Reminder(first: -20, second: -5))
        await before.rebuild()
        let placed = before.center.requests
        try #require(placed.count > 2, "too few reminders were placed to tell the last one from the rest")

        for request in placed.dropLast() {
            let edge = try #require(ReminderKey(identifier: request.identifier)?.edge)
            #expect(
                request.content.body.hasPrefix(edge == .start ? "Starts " : "Until Maghrib · "),
                "a reminder reads '\(request.content.body)', not the line My Wird gives the entry at that moment"
            )
        }
        #expect(placed.last?.content.body == "Open Wird to keep your reminders coming.")

        let begun = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        begun.remindEvery(Reminder(first: 10))
        await begun.rebuild()
        #expect(
            begun.center.requests.first?.content.body.hasPrefix("Until Maghrib · ") == true,
            "a reminder after its Program began still says when it starts"
        )
    }

    // MARK: - The end fire never outlives its window

    @Test func theEndFireNeverLandsAfterItsWindowCloses() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        bench.remindEvery(Reminder(second: 30))

        await bench.rebuild()

        let ends = bench.center.requests.filter { ReminderKey(identifier: $0.identifier)?.edge == .end }
        var checked = 0
        for request in ends {
            let key = try #require(ReminderKey(identifier: request.identifier))
            let window = try #require(bench.window(startingAt: key.windowStart))
            let firesAt = try #require(bench.fireDate(of: request))
            #expect(
                firesAt <= window.endAt,
                """
                a reminder stands \(Int(firesAt.timeIntervalSince(window.endAt) / 60)) minutes past the close of its \
                window: it would come only where the reader had not finished, and so tell of something missed
                """
            )
            checked += 1
        }
        #expect(checked > 3, "the sweep read \(checked) end fires — an empty sweep passes every assertion in it")
    }

    @Test func theHorizonIsTheLastFireActuallyPlacedRatherThanTheRangeWalked() async throws {
        let bench = try Bench(programs: [Bench.wholeDay(id: 1, position: 0)])
        bench.remindEvery()

        await bench.rebuild()

        #expect(
            bench.scheduler.horizon == bench.fireDates().last,
            "Settings states the horizon the fill reached, not the one it walked to"
        )
        #expect(
            (bench.scheduler.horizon ?? .distantFuture)
                < Date.noonInMakkah.addingTimeInterval(Double(ReminderPlanner.horizonDays) * 86400),
            "the horizon ran past the range the planner walks, which no fire could have reached"
        )
    }
}

private extension Character {
    var isLatinLetter: Bool { ("a" ... "z").contains(lowercased()) }
}
