import Foundation
import UIKit
import UserNotifications
import WirdDomain
import WirdStore

#if DEBUG
    extension AppModels {
        /// What the launch arguments of a UI test ask to find here.
        func fillForUITesting() {
            selectForUITesting(programIDs: UITestLaunch.selectedProgramIDs)
            sayForUITesting(programIDs: UITestLaunch.saidProgramIDs)
            sayForUITesting(programIDs: UITestLaunch.begunProgramIDs, practices: 1)
            if let read = UITestLaunch.juzRead {
                readInSharesForUITesting(read: read, lastMonth: UITestLaunch.isLastMonth)
            }
            if UITestLaunch.keepsHistory {
                keepHistoryForUITesting()
            }
            for ayahID in UITestLaunch.bookmarkedAyahIDs {
                stores.places.addBookmark(at: ayahID)
            }
            if UITestLaunch.writesNotes {
                writeNotesForUITesting()
            }
            if let programID = UITestLaunch.remindedProgramID {
                Task { await remindForUITesting(programID: programID) }
            }
        }

        /// The Notes the frames show: two Sets, one Note with no words of its own.
        func writeNotesForUITesting() {
            let samples = [
                ("Intentions", [
                    (
                        "Before the morning",
                        "To begin the day with remembrance, before the phone. Before the news, before anyone asks."
                    ),
                    ("Patience", ""),
                    ("On a journey", "Say it at the door, before leaving."),
                ]),
                ("For my family", [
                    (
                        "My parents",
                        """
                        Every evening, after Maghrib.

                        Name each of them. Ask for their health and their ease, and mercy for those who have passed. \
                        Then sit a moment before rising.
                        """
                    ),
                    ("My children", "Their names, one by one."),
                ]),
            ]
            for (name, notes) in samples {
                let set = stores.notes.createSet(name: name)
                for (title, body) in notes.reversed() {
                    stores.notes.create(in: set, title: title, body: body, firstSetNamed: name)
                }
            }
        }

        func selectForUITesting(programIDs: [Int]) {
            for programID in programIDs {
                stores.myWird.add(.shipped(programID))
            }
        }

        /// Gives a Program its reminder as Today places it, and brings the next one two seconds after the app is left.
        func remindForUITesting(programID: Int) async {
            guard var entry = stores.myWird.programs.first(where: { $0.program.id == .shipped(programID) })
            else { return }
            entry.entry.reminder = Reminder(first: 0)
            stores.myWird.keepTimeAndReminder(of: [entry])
            while times.context == nil {
                try? await Task.sleep(for: .milliseconds(200))
            }
            await reminders.permission.askOnce()
            await reminders.rebuildNow()
            let left = NotificationCenter.default.notifications(named: UIApplication.didEnterBackgroundNotification)
            for await _ in left.map({ _ in }) {
                let center = LiveNotificationCenter()
                let next = await center.pendingRequests()
                    .first { ReminderKey(identifier: $0.identifier)?.entryID == entry.id }
                guard let next else { return }
                try? await center.add(UNNotificationRequest(
                    identifier: next.identifier, content: next.content,
                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
                ))
                return
            }
        }

        /// Says the first `practices` of each Program in the time at hand now, or every one of them where `nil`.
        func sayForUITesting(programIDs: [Int], practices: Int? = nil) {
            for entry in stores.myWird.programs where programIDs.contains(entry.program.id.shippedID ?? 0) {
                let time = ReadingTime(
                    period: ScheduleEvaluator().period(for: entry, at: now(), context: times.context), isEarly: false
                )
                guard var opening = openings.reading(entry.program, as: entry, in: time) else { continue }
                for practice in entry.program.practices.prefix(practices ?? .max) {
                    opening = openings.record(.setCompleted(true), on: practice.id, in: opening)
                }
            }
        }

        /// «The Whole Qur’an», a juzʾ each day within the month, in a Collection of the reader's and in My Wird, read
        /// through its first `read`.
        func readInSharesForUITesting(read: Int, lastMonth: Bool = false) {
            guard let collectionID = stores.library.createCollection(name: "Friday", summary: nil),
                  let programID = stores.library.addProgram(
                      to: collectionID,
                      name: "The Whole Qur’an",
                      schedule: Schedule(
                          resets: .monthly,
                          daily: DailyWindow(
                              from: AnchoredTime(anchor: .fajr, offsetMinutes: 0),
                              until: AnchoredTime(anchor: .isha, offsetMinutes: 0)
                          )
                      ),
                      isReading: true
                  ),
                  let practiceID = stores.library.addPractice(
                      to: programID, selection: .quranJuzRange(startJuzID: 1, count: 30), goal: nil, share: Share(
                          amount: 1,
                          unit: .juz
                      )
                  ),
                  let program = stores.library.programs.first(where: { $0.id == programID }),
                  let range = corpus.sharedRange(of: program.practices[0].selection, by: Share(amount: 1, unit: .juz))
            else { return }
            stores.myWird.add(programID)
            guard let through = range.ayat.last(where: { $0.unit == read })?.id,
                  let entry = stores.myWird.programs.first(where: { $0.program.id == programID }) else { return }
            let month = ScheduleEvaluator().period(for: entry, at: now(), context: times.context)
            let past = ScheduleEvaluator().period(
                for: entry, at: month.startAt.addingTimeInterval(-86400), context: times.context
            )
            let time = ReadingTime(period: lastMonth ? past : month, isEarly: false)
            guard let opening = openings.reading(program, as: entry, in: time) else { return }
            openings.record(
                .read(through: through, range: range, opening: time.period.window?.startAt), on: practiceID, in: opening
            )
        }

        /// What was said of each Program on some days past, the last of them in another year: whole, in part, or only
        /// begun.
        func keepHistoryForUITesting() {
            for (index, daysAgo) in [0, 1, 3, 9, 10, 400].enumerated() {
                let instant = now().addingTimeInterval(Double(-daysAgo * 86400))
                for (place, entry) in stores.myWird.programs.enumerated() {
                    let period = ScheduleEvaluator().period(for: entry, at: instant, context: times.context)
                    let practices = entry.program.practices
                    let openedAt = period.window?.startAt ?? instant
                    let begunAt = min(openedAt.addingTimeInterval(Double(600 * (place + 1))), now())
                    let said = (index + place).isMultiple(of: 3) ? min(place, practices.count) : practices.count
                    let sitting = Sitting(
                        id: UUID(), programID: entry.program.id, entryID: entry.id, openedAt: openedAt,
                        day: ScheduleEvaluator().day(of: openedAt, context: times.context),
                        periodStart: period.startAt, periodEnd: period.endAt, begunAt: begunAt,
                        endedAt: said == practices.count || daysAgo > 0 ? begunAt : nil, isCarriedOver: false,
                        portion: practices,
                        progress: Dictionary(uniqueKeysWithValues: practices.prefix(max(said, 1)).map {
                            ($0.id, PracticeProgress(count: 1, isCompleted: said > 0))
                        })
                    )
                    stores.sittings.record(
                        .advance(1, toward: nil), on: practices[0].id, of: practices, in: sitting, at: now()
                    )
                }
            }
        }
    }
#endif
