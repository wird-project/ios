import Foundation
import Observation
import WirdDomain
import WirdStore
import WirdUI

/// Opens Programs to be said or read, and keeps what is said of them under the time it belongs to.
@Observable
final class Openings {
    @ObservationIgnored let stores: UserStores
    @ObservationIgnored let times: PlaceAndTimes
    @ObservationIgnored let schedule = ScheduleEvaluator()
    @ObservationIgnored let corpus: Corpus
    @ObservationIgnored private let now: () -> Date
    /// Whether a reading asked for could not be opened, until that is said.
    var didNotOpen = false

    init(stores: UserStores, times: PlaceAndTimes, corpus: Corpus, now: @escaping () -> Date) {
        self.stores = stores
        self.times = times
        self.now = now
        self.corpus = corpus
    }

    // MARK: - The time, and what was said in it

    /// Which time a reading opened now belongs to.
    func time(of program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program) -> ReadingTime {
        let scheduled: any Scheduled = entry ?? program
        return schedule.readingTime(of: scheduled, from: door, at: now(), context: times.context) { last in
            stores.sittings.sittings(in: last).first?
                .isHalfSaid(over: program.practices, in: last.window) ?? false
        }
    }

    /// What was said of a Program in this time, where anything was. What was read early is over once its Program has
    /// opened since.
    func kept(of program: Program, in time: ReadingTime) -> Sitting? {
        let isShared = program.sharedPractice != nil
        let kept = stores.sittings.sittings(in: time.sittingPeriod(inShares: isShared)).first
        guard let kept, time.isEarly, !isShared, let last = time.period.window else { return kept }
        return kept.begunAt < last.startAt ? nil : kept
    }

    /// What was said of an entry in one of its windows.
    func kept(of entry: MyWirdEntry, in window: ScheduleWindow) -> Sitting? {
        guard let schedule = entry.schedule, let context = times.context else { return nil }
        return self.schedule.period(of: window, under: schedule, context: context)
            .flatMap { stores.sittings.sittings(in: $0).first }
    }

    /// Whether Today shows a Program as not said once this sitting is removed: it is said whole, and the time it was
    /// said in is still open.
    func isOpenAgain(without sitting: Sitting) -> Bool {
        guard let context = times.context, sitting.periodEnd > now(),
              let entry = stores.myWird.programs.first(where: { $0.program.id == sitting.programID }),
              sitting.isComplete(over: entry.program.practices)
        else { return false }
        return schedule.windowsOpen(at: now(), among: [entry], context: context).contains {
            kept(of: entry, in: $0)?.id == sitting.id
        }
    }

    // MARK: - Opening

    /// A Program opened on the reading screen, or `nil` where it has nothing to say.
    func reading(
        _ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, again: Bool = false
    ) -> ReadingOpening? {
        reading(program, as: entry, from: door, in: time(of: program, as: entry, from: door), again: again)
    }

    func reading(
        _ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, in time: ReadingTime,
        again: Bool = false
    ) -> ReadingOpening? {
        guard !program.practices.isEmpty else { return nil }
        return ReadingOpening(
            program: program, entry: entry, door: door, time: time, isAgain: again,
            sitting: (again ? nil : kept(of: program, in: time)) ?? fresh(program, in: time)
        )
    }

    /// The same Program from its beginning, as it stands now.
    func again(_ opening: ReadingOpening) -> ReadingOpening? {
        reading(standing(opening.program), as: opening.entry, from: opening.door, again: true)
    }

    /// What to say in place of this sitting once its Program has opened again, or `nil` while it has not.
    func renewed(_ opening: ReadingOpening) -> ReadingOpening? {
        let last = time(of: opening.program, as: opening.entry, from: opening.door).period
        let isOver = opening.time.isEarly
            ? last.window.map { $0.startAt > opening.sitting.begunAt } ?? false
            : opening.sitting.isFollowed(by: last)
        return isOver ? reading(standing(opening.program), as: opening.entry, from: opening.door) : nil
    }

    /// What else in the reader's round is open now and not yet said, the readings of the Qurʾān first (docs/rules.md,
    /// Rule 10).
    func openNow(besides programID: ContentID) -> [ProgramCard] {
        guard let context = times.context else { return [] }
        let round = stores.myWird.programs
        let windows = schedule.feed(at: now(), among: round, context: context)?.now ?? []
        let open = windows.compactMap { window in
            round.first { $0.id == window.entryID }.map { card(of: $0, in: window) }
        }.filter { $0.program.id != programID && !$0.isSaid && !$0.program.practices.isEmpty }
        return open.filter(\.program.readsTheQuran) + open.filter { !$0.program.readsTheQuran }
    }

    private func standing(_ program: Program) -> Program {
        stores.library.programs.first { $0.id == program.id } ?? program
    }

    private func fresh(_ program: Program, in time: ReadingTime) -> Sitting {
        Sitting(
            saying: program.practices, in: time.sittingPeriod(inShares: program.sharedPractice != nil), at: now()
        )
    }

    // MARK: - Keeping

    /// The opening as it stands by now: said further on another screen or a reminder, or begun there, or from its
    /// beginning where its sitting was removed from History.
    func standing(_ opening: ReadingOpening) -> ReadingOpening {
        var opening = opening
        if let stored = stores.sittings.sitting(opening.sitting.id) {
            opening.sitting = stored
        } else if !opening.isAgain, let other = kept(of: opening.program, in: opening.time) {
            opening.sitting = other
        } else if opening.sitting.isBegun {
            opening.sitting = fresh(opening.program, in: opening.time)
        }
        return opening
    }

    /// Keeps one act, on the opening as it stands by now. Of a Program deleted since, nothing is kept.
    @discardableResult
    func record(_ act: SittingAct, on practiceID: ContentID, in opening: ReadingOpening) -> ReadingOpening {
        guard stores.library.programs.contains(where: { $0.id == opening.program.id }) else { return opening }
        let (instant, before) = (now(), standing(opening))
        var begun = before.sitting.progress.isEmpty ? before.sitting.begun(at: instant) : before.sitting
        begun.day = begun.day ?? schedule.day(of: begun.openedAt, context: times.context)
        var after = before
        after.sitting = stores.sittings.record(
            act, on: practiceID, of: opening.program.practices, in: begun, at: instant
        )
        return after
    }

    /// Gives a Practice of the reader's own another number, in its Program and in this sitting.
    func setCount(_ goal: Goal, of practice: Practice, in opening: ReadingOpening) -> ReadingOpening {
        var opening = standing(opening)
        opening.sitting = stores.sittings.setCount(
            goal, of: practice, among: opening.program.practices, in: opening.sitting
        )
        return opening
    }
}
