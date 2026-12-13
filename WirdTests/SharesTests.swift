import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// A reading in shares over the Qurʾān itself: where each share begins and ends, and what it is called.
@MainActor
struct SharesTests {
    @Test(.needsQuran) func aReadingInSharesListsWhatIsLeftFromThePlaceInItsOwnWords() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        app.readInSharesForUITesting(read: 11)
        let program = try #require(app.stores.myWird.programs.first?.program)
        let reading = try #require(program.practices.first)
        let range = try app.corpus.reader().sharedRange(of: reading.selection, by: try #require(reading.share))
        let kept = app.openings.kept(
            of: program, in: app.openings.time(of: program, as: app.stores.myWird.programs.first)
        )
        let shares = range.shares(after: kept?[reading.id].place)
        let words = ShareWords(range, by: .juz, in: app.corpus, locale: Locale(identifier: "en"))

        #expect(shares.count == 19)
        #expect(words.title(of: shares[0]) == "Juzʾ 12")
        #expect(words.line(of: shares[0], isNext: true) == "Hud 6 to Yusuf 52 · Up next")
        #expect(words.line(of: shares[1], isNext: false) == "Yusuf 53 to Ibrahim 52")
    }

    @Test(.needsQuran) func aShareOpenedIsKeptOpenUntilSomethingOfItIsReadAndIsNamedByItsShare() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        app.readInSharesForUITesting(read: 1)
        let entry = try #require(app.stores.myWird.programs.first)
        let share = try #require(app.openings.share(of: entry.program, as: entry)?.share)

        #expect(app.openings
            .nextShare(of: entry.program, as: entry, locale: Locale(identifier: "en")) == "Juzʾ 2")
        app.openings.opened(share)
        #expect(app.stores.myWird.entries.first?.isShareOpened == true)
        app.openings.read(share, through: share.ayat.lowerBound)
        #expect(app.stores.myWird.entries.first?.isShareOpened == false)
    }

    @Test(.needsQuran) func aPlaceSetBeforeTheShareMovesTheReadingBack() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        app.readInSharesForUITesting(read: 1)
        let entry = try #require(app.stores.myWird.programs.first)
        let share = try #require(app.openings.share(of: entry.program, as: entry)?.share)

        app.openings.read(share, through: 2100)
        let next = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: next.ayat.lowerBound)?.verseKey == "2:101")
    }

    @Test(.needsQuran) func aReadingOfAllOfItOpensAsOneShareOfTheWholeQuran() throws {
        let app = AppModels.bundledPreview(language: .english)
        let collectionID = try #require(app.stores.library.createCollection(name: "Friday", summary: nil))
        let programID = try #require(app.stores.library.addProgram(
            to: collectionID,
            name: "The Whole Qur’an",
            schedule: nil,
            isReading: true
        ))
        app.stores.library.addPractice(
            to: programID,
            selection: .quranJuzRange(startJuzID: 1, count: 30),
            goal: nil,
            share: .whole
        )
        let program = try #require(app.stores.library.programs.first { $0.id == programID })

        let share = try #require(app.openings.share(of: program, as: nil)?.share)
        #expect(share.pages == 1 ... 604)
        #expect(share.isKhatm)
        #expect(app.openings
            .nextShare(of: program, as: nil, locale: Locale(identifier: "en")) == "Al-Fatihah 1 to An-Nas 6")
    }

    @Test(.needsQuran) func aShareOpensInTheMushafAfterThePlaceAndTheNextOnceItIsRead() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        app.readInSharesForUITesting(read: 1)
        let entry = try #require(app.stores.myWird.programs.first)
        let second = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        let start = try app.corpus.reader().ayahReference(ayahID: second.ayat.lowerBound)
        #expect(second.pages == 22 ... 41 && start?.verseKey == "2:142", "juzʾ 2 begins at Al-Baqarah 142")
        #expect(second.isKhatm, "the fixture reads from al-Fātiḥah to an-Nās")

        app.openings.read(second, through: second.ayat.upperBound)
        let third = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: third.ayat.lowerBound)?.verseKey == "2:253")

        let kept = try #require(app.openings.kept(of: entry.program, in: second.opening.time))
        app.stores.sittings.removeOpening(
            at: try #require(kept[second.practice.id].openings.last).openedAt,
            from: kept.id
        )
        let left = try #require(app.openings.kept(of: entry.program, in: second.opening.time))
        #expect(left[second.practice.id].openings.count == kept[second.practice.id].openings.count - 1)
        #expect(left[second.practice.id].place == kept[second.practice.id].place, "only the line leaves")
    }

    /// On the first day of a Hijri month, on its sixth and on its last: what was left is the month's before.
    @Test(.needsQuran, arguments: [-5, 0, 23])
    func aKhatmLastMonthLeftIsAskedAboutAndGoesOnFromItsPlaceOrFromTheStart(days: Double) throws {
        let app = AppModels.bundledPreview(language: .english, now: clock(from: .noonInMakkah + days * 86400))
        app.readInSharesForUITesting(read: 23, lastMonth: true)
        let entry = try #require(app.stores.myWird.programs.first)
        let question = try #require(app.openings.question(
            of: entry.program,
            as: entry,
            in: Locale(identifier: "en")
        ))
        #expect(question.part == "Juzʾ 24")
        #expect(question.resets == .monthly && question.isKhatm, "worded as a khatm's month")

        let carried = try #require(app
            .openings.share(of: entry.program, as: entry, carryingOn: question.unfinished)?.share)
        let again = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: carried.ayat.lowerBound)?.verseKey == "39:32")
        #expect(try app.corpus.reader().ayahReference(ayahID: again.ayat.lowerBound)?.verseKey == "1:1")

        app.openings.read(carried, through: carried.ayat.upperBound)
        #expect(
            app.openings.question(of: entry.program, as: entry, in: Locale(identifier: "en")) == nil,
            "asked again"
        )
        let next = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: next.ayat.lowerBound)?.verseKey == "41:47")
    }

    @Test(.needsQuran) func aKhatmFinishedOpensAgainAtAlFatihahAsANewReading() throws {
        let app = AppModels.bundledPreview(language: .english, now: clock())
        app.readInSharesForUITesting(read: 30)
        let entry = try #require(app.stores.myWird.programs.first)
        let time = app.openings.time(of: entry.program, as: entry)
        let finished = try #require(app.openings.kept(of: entry.program, in: time))
        #expect(app.openings.share(of: entry.program, as: entry) == nil, "the khatm is read to its end")

        let first = try #require(app.openings.share(of: entry.program, as: entry, again: true)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: first.ayat.lowerBound)?.verseKey == "1:1")
        app.openings.read(first, through: first.ayat.upperBound)
        let second = try #require(app.openings.share(of: entry.program, as: entry)?.share)
        #expect(try app.corpus.reader().ayahReference(ayahID: second.ayat.lowerBound)?.verseKey == "2:142")
        #expect(
            app.openings.kept(of: entry.program, in: time)?.id != finished.id,
            "the finished khatm stays in History as it stood"
        )
    }
}
