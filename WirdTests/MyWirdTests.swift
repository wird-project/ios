import Foundation
import Testing
import UIKit
@testable import Wird
import WirdDomain
import WirdStore

@MainActor
struct MyWirdTests {
    @Test func everyShippedProgramWearsAPictureTheAppCarries() throws {
        let shipped = try AppModels.bundledPreview().corpus.reader().programs()
        #expect(!shipped.isEmpty)
        for program in shipped {
            let name = try #require(program.picture)
            #expect(ProgramPicture.byTheHour.contains(name), "\(program.id.identifierToken) wears \(name)")
        }

        #expect(ProgramPicture.byTheHour.contains(ProgramPicture.forTheReadersOwn))
        for name in ProgramPicture.byTheHour {
            for crop in ["window", "capsule", "cover", "ground", "chip", "reading"] {
                #expect(UIImage(named: "\(crop)-\(name)") != nil, "\(crop)-\(name)")
            }
            #expect(UIColor(named: "solid-\(name)") != nil, "solid-\(name)")
        }
    }

    @Test func undoPutsAProgramBackWhereItStood() throws {
        let app = AppModels.bundledPreview()
        for id in [1001, 6801, 12901] {
            app.stores.myWird.add(.shipped(id))
        }
        let before = app.stores.myWird.programs.map(\.program.id)
        let middle = try #require(app.stores.myWird.programs.dropFirst().first)

        app.stores.myWird.remove(middle.id)
        #expect(app.stores.myWird.programs.map(\.program.id) == [before[0], before[2]])

        app.stores.myWird.undoRemoval()
        #expect(app.stores.myWird.programs.map(\.program.id) == before)
    }

    @Test func theWholeWirdHoldsEveryProgramOnceInTheOrderItComes() {
        let app = AppModels.bundledPreview()
        for id in [1001, 2702, 11901, 2701, 2505, 6801, 2504, 101] {
            app.stores.myWird.add(.shipped(id))
        }
        app.stores.myWird.keep(app.stores.myWird.programs.reversed())

        let wird = WholeWird(app.stores.myWird.programs, by: ScheduleEvaluator(), at: .noonInMakkah)
        #expect(wird.whenItHappens.map(\.program.id) == [.shipped(6801), .shipped(1001)])
        #expect(wird.everyDay.map(\.program.id) == [2504, 2505, 101, 2701, 2702].map { .shipped($0) })
        #expect(wird.onItsDay.map(\.entry.program.id) == [.shipped(11901)])
        #expect(wird.onItsDay.first?.next != nil)
    }

    @Test func myWirdIsLeftWithWhatIsKeptInTheOrderItIsGiven() {
        let app = AppModels.bundledPreview()
        [1001, 6801, 2701, 12901].forEach { app.stores.myWird.add(.shipped($0)) }
        let wird = app.stores.myWird.programs
        var morning = wird[2]
        morning.entry.reminder = Reminder(first: -15)

        app.stores.myWird.keep([wird[3], morning, wird[0]])
        #expect(app.stores.myWird.entries.map(\.id) == [wird[3].id, morning.id, wird[0].id])
        #expect(app.stores.myWird.entries.map(\.reminder) == [nil, Reminder(first: -15), nil])
    }

    @Test func theRemindersAreListedByTimeOfDayFromFajrAndOnlyThoseThatRemind() {
        let app = AppModels.bundledPreview()
        [2505, 2501, 101].forEach { app.stores.myWird.add(.shipped($0)) }
        let (isha, fajr, waking) = (
            app.stores.myWird.programs[0],
            app.stores.myWird.programs[1],
            app.stores.myWird.programs[2]
        )
        app.stores.myWird.keepTimeAndReminder(of: [isha, fajr].map { entry in
            var entry = entry
            entry.entry.reminder = Reminder(first: entry.id == isha.id ? 5 : 10)
            return entry
        })

        for context in [app.times.context, nil] {
            let reminding = app.stores.myWird.programs.byReminder(on: .noonInMakkah, in: context)
            #expect(reminding.map(\.id) == [fajr.id, isha.id])
            #expect(!reminding.contains { $0.id == waking.id })
        }
    }

    @Test func theRemindersAreInTheOrderTheyComeAndNotInThatOfTheirPrayers() {
        let app = AppModels.bundledPreview()
        [2701, 2702].forEach { app.stores.myWird.add(.shipped($0), reminder: Reminder(first: 0)) }
        let ids = app.stores.myWird.entries.map(\.id)
        func time(_ anchor: PrayerAnchor, _ minutes: Int) -> AnchoredTime {
            AnchoredTime(anchor: anchor, offsetMinutes: minutes)
        }
        // Four hours after Dhuhr is past ʿAsr all the year in Makkah.
        let begins = [ids[0]: time(.dhuhr, 240), ids[1]: time(.asr, 0)]
        app.stores.myWird.keepTimeAndReminder(of: app.stores.myWird.programs.map { entry in
            var entry = entry
            entry.entry.time = begins[entry.id].map { DailyWindow(from: $0, until: time(.isha, 0)) }
            return entry
        })

        func order(_ context: EvaluationContext?) -> [UUID] {
            app.stores.myWird.programs.byReminder(on: .noonInMakkah, in: context).map(\.id)
        }
        #expect(order(app.times.context) == [ids[1], ids[0]])
        #expect(order(nil) == ids, "with no place there is only the order of the prayers")
    }

    @Test func aSittingIsBegunFromItsFirstPracticeAndSaidWithItsLast() {
        let practices = (1 ... 3).map {
            Practice(id: .shipped($0), selection: .dhikr(dhikrID: $0), goal: nil, proof: [])
        }
        var sitting = Sitting(saying: practices, in: .untimed(.shipped(1)))
        #expect(Said(nil, over: practices, in: nil) == .notBegun)

        sitting.apply(.setCompleted(true), to: .shipped(1), over: practices)
        #expect(Said(sitting, over: practices, in: nil) == .begun(complete: 1, next: 2, total: 3))

        sitting.apply(.setCompleted(true), to: .shipped(2), over: practices)
        sitting.apply(.setCompleted(true), to: .shipped(3), over: practices)
        #expect(Said(sitting, over: practices, in: nil) == .said)
    }

    @Test func aReadingInSharesIsSaidForTheWindowItsShareWasReadIn() {
        let reading = [Practice(
            id: .shipped(1), selection: .quranSurah(surahID: 2), goal: nil, share: Share(amount: 3, unit: .ayat),
            proof: []
        )]
        let range = SharedRange(amount: 3, ayat: (2001 ... 2010).map { .init(id: $0, unit: $0) })
        let start = Date(timeIntervalSince1970: 1_787_100_000)
        let hours = DailyWindow(
            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0)
        )
        let today = ScheduleWindow(programID: .shipped(1), startAt: start, endAt: start + 7 * 3600, hours: hours)
        let tomorrow = ScheduleWindow(
            programID: .shipped(1), startAt: start + 86400, endAt: start + 86400 + 7 * 3600, hours: hours
        )
        var sitting = Sitting(saying: reading, in: .unending(today))

        sitting.apply(.read(through: 2002, range: range, opening: today.startAt), to: .shipped(1), over: reading)
        #expect(Said(sitting, over: reading, in: today).isBegun)

        sitting.apply(.read(through: 2003, range: range, opening: today.startAt), to: .shipped(1), over: reading)
        #expect(Said(sitting, over: reading, in: today) == .said)
        #expect(Said(sitting, over: reading, in: tomorrow) == .notBegun)
    }
}
