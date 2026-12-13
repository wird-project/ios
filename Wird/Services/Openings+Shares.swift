import Foundation
import WirdDomain
import WirdStore
import WirdUI

/// What opening a Program leads to.
enum Opened {
    /// A reading the last week, month or year left unfinished: first, where it goes on from.
    case question(NewPeriodQuestion)
    case mushaf(MushafOpening)
    /// The reading screen.
    case words
}

extension Openings {
    /// A reading in shares opens in the muṣḥaf at its share, and once it is finished at its beginning as a new reading;
    /// anything else on the reading screen.
    func open(
        _ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, in locale: Locale
    ) -> Opened? {
        guard program.sharedPractice != nil else { return program.practices.isEmpty ? nil : .words }
        if let question = question(of: program, as: entry, from: door, in: locale) {
            return .question(question)
        }
        return orSay(
            share(of: program, as: entry, from: door) ?? share(of: program, as: entry, from: door, again: true)
        )
        .map(Opened.mushaf)
    }

    /// The muṣḥaf at the āyāt of a Practice, with the rest faded.
    func mushaf(at selection: Selection) -> MushafOpening? {
        orSay(corpus.opening(at: selection))
    }

    /// The muṣḥaf at one share of a reading.
    func mushaf(at share: ArraySlice<SharedRange.Ayah>) -> MushafOpening? {
        orSay(corpus.opening(at: share))
    }

    private func orSay(_ opening: MushafOpening?) -> MushafOpening? {
        didNotOpen = opening == nil
        return opening
    }

    /// The muṣḥaf at the next share of a reading in shares, or at the share after where last month's stopped, or
    /// `again` at its first share as a new reading. `nil` where the Program is not one, or it is read to its end.
    func share(
        of program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program,
        carryingOn unfinished: Sitting? = nil, again: Bool = false
    ) -> MushafOpening? {
        guard let practice = program.sharedPractice, let share = practice.share,
              var opening = reading(program, as: entry, from: door, again: again)
        else { return nil }
        if let unfinished {
            opening.sitting = Sitting(
                carryingOn: unfinished, saying: program.practices, in: opening.time.period, at: opening.sitting.begunAt
            )
        }
        guard let range = corpus.sharedRange(of: practice.selection, by: share),
              let next = range.shares(after: opening.sitting[practice.id].place).first,
              let first = next.first.flatMap({ corpus.place(of: $0.id) }),
              let last = next.last.flatMap({ corpus.place(of: $0.id) })
        else { return nil }
        return MushafOpening(place: first, share: ShareReading(
            opening: opening, practice: practice, range: range, ayat: first.id ... last.id,
            pages: first.page ... last.page, isKhatm: isWholeQuran(range)
        ))
    }

    private func isWholeQuran(_ range: SharedRange) -> Bool {
        range.ayat.first.flatMap { corpus.place(of: $0.id) }?.ayah.verseKey == "1:1"
            && range.ayat.last.flatMap { corpus.place(of: $0.id) }?.ayah.verseKey == "114:6"
    }

    /// The share a reminder names: the next one, or the one the reading would go on from where that is asked first.
    func remindedShare(of entry: MyWirdEntry) -> ShareReading? {
        share(
            of: entry.program, as: entry, carryingOn: unfinished(entry.program, as: entry, from: .program)
        )?.share
    }

    /// A share stands open in the muṣḥaf.
    func opened(_ share: ShareReading) {
        stores.myWird.keepShareOpened(true, of: share.opening.program.id)
    }

    /// Keeps a share read up to an āyah, under the time it was opened in.
    func read(_ share: ShareReading, through ayahID: Int) {
        let opening = share.opening
        stores.myWird.keepShareOpened(false, of: opening.program.id)
        record(
            .read(
                through: ayahID, range: share.range, opening: opening.time.period.window?.startAt,
                isEarly: opening.time.isEarly
            ),
            on: share.practice.id, in: opening
        )
    }

    /// The last āyah read of a share's reading by now, here or elsewhere.
    func place(in share: ShareReading) -> Int? {
        standing(share.opening).sitting[share.practice.id].place
    }

    // MARK: - A new week, month or year

    /// Where a reading in shares that the last week, month or year left unfinished goes on from, while this one has
    /// nothing of its own yet.
    func question(
        of program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, marks: Bool = false,
        in locale: Locale
    ) -> NewPeriodQuestion? {
        guard let resets = program.schedule?.resets, let unfinished = unfinished(program, as: entry, from: door),
              let carried = share(of: program, as: entry, from: door, carryingOn: unfinished)?.share,
              let unit = carried.practice.share?.unit,
              let next = carried.range.shares(after: unfinished[carried.practice.id].place).first
        else { return nil }
        return NewPeriodQuestion(
            program: program, entry: entry, door: door, marks: marks, unfinished: unfinished,
            part: ShareWords(carried.range, by: unit, in: corpus, locale: locale).title(of: next),
            resets: resets, isKhatm: carried.isKhatm
        )
    }

    private func unfinished(_ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor) -> Sitting? {
        guard let resets = program.schedule?.resets, [.weekly, .monthly, .yearly].contains(resets),
              program.sharedPractice != nil
        else { return nil }
        return stores.sittings.unfinishedReading(before: time(of: program, as: entry, from: door).period)
    }

    /// The question's answer: goes on from the place the last one reached, or begins. `nil` where it asked before
    /// marking: the share is marked read then, and none opens.
    func answer(_ question: NewPeriodQuestion, goingOn: Bool) -> MushafOpening? {
        let opening = share(
            of: question.program, as: question.entry, from: question.door,
            carryingOn: goingOn ? question.unfinished : nil
        )
        guard question.marks else { return orSay(opening) }
        if let share = opening?.share {
            read(share, through: share.ayat.upperBound)
        }
        return nil
    }

    // MARK: - Marked as read

    /// Whether «Mark as Read» has something to mark: this time's share is not read yet, nor the reading finished.
    func canMarkAsRead(_ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program) -> Bool {
        guard let practice = program.sharedPractice else { return false }
        let time = time(of: program, as: entry, from: door)
        guard let kept = kept(of: program, in: time) else { return true }
        return !kept[practice.id].isCompleted && !kept.hasReadShare(of: practice, in: time)
    }

    /// Marks this time's share read, from a paper muṣḥaf or by heart. Where the last week, month or year left the
    /// reading unfinished it marks nothing, and gives the question to ask first.
    func markAsRead(
        _ program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, in locale: Locale
    ) -> NewPeriodQuestion? {
        guard canMarkAsRead(program, as: entry, from: door) else { return nil }
        if let question = question(of: program, as: entry, from: door, marks: true, in: locale) {
            return question
        }
        if let share = share(of: program, as: entry, from: door)?.share {
            read(share, through: share.ayat.upperBound)
        }
        return nil
    }

    /// «Mark as Read» on a reminder, which marks its own time, and once: every Practice said to its count, or a
    /// reading's share read. Gives the question where it must be asked first.
    func markAsRead(reminderOf entry: MyWirdEntry, openingAt start: Date, in locale: Locale) -> NewPeriodQuestion? {
        let (program, door) = (entry.program, ReadingDoor.reminder(start))
        guard program.sharedPractice == nil else {
            return markAsRead(program, as: entry, from: door, in: locale)
        }
        guard var opening = reading(program, as: entry, from: door) else { return nil }
        for practice in program.practices where !opening.sitting[practice.id].isCompleted {
            let left = (practice.goal?.count ?? 0) - opening.sitting[practice.id].count
            opening = record(
                left > 0 ? .advance(left, toward: practice.goal) : .setCompleted(true), on: practice.id, in: opening
            )
        }
        return nil
    }

    // MARK: - Words

    /// «Juzʾ 12»: the share a reading in shares opens on next.
    func nextShare(
        of program: Program, as entry: MyWirdEntry?, from door: ReadingDoor = .program, locale: Locale
    ) -> String? {
        share(of: program, as: entry, from: door)?.share.flatMap { title(of: $0, locale: locale) }
    }

    /// «Juzʾ 12».
    func title(of share: ShareReading, locale: Locale) -> String? {
        guard let unit = share.practice.share?.unit else { return nil }
        let ayat = share.range.ayat.filter { share.ayat.contains($0.id) }
        return ShareWords(share.range, by: unit, in: corpus, locale: locale).title(of: ArraySlice(ayat))
    }

    /// What an opening read, by its units, and how many pages where it did not read its share whole.
    func part(of opening: PracticeProgress.Opening, in program: Program, locale: Locale) -> SharePart? {
        guard let practice = program.sharedPractice, let share = practice.share,
              let range = corpus.sharedRange(of: practice.selection, by: share),
              case let read = ArraySlice(range.ayat.filter {
                  (opening.fromAyahID ... opening.throughAyahID).contains($0.id)
              }),
              !read.isEmpty,
              let first = corpus.place(of: opening.fromAyahID), let last = corpus.place(of: opening.throughAyahID)
        else { return nil }
        return SharePart(
            title: ShareWords(range, by: share.unit, in: corpus, locale: locale).title(of: read),
            pages: opening.isRead ? nil : last.page - first.page + 1,
            isJuzOrHizb: share.unit == .juz || share.unit == .hizb
        )
    }
}
