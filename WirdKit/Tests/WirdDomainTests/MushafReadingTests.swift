import Testing
import WirdDomain

/// The rules Page, Lines and Scroll share. Pages here are of ten āyāt, 1 to 10, 11 to 20, and so on.
struct MushafReadingTests {
    private func page(_ number: Int) -> ClosedRange<Int> {
        (number - 1) * 10 + 1 ... number * 10
    }

    /// A share of pages 3 to 6, with pages 1 and 2 read in an earlier opening.
    private func share(from first: Int = 21) -> MushafReading {
        MushafReading(at: first, share: .init(ayat: Array(1 ... 60), first: first))
    }

    // MARK: - A share, page by page

    @Test func aTurnMarksThePageLeft() {
        var reading = share()
        #expect(reading.readTo == 20)
        reading.turn(from: 21, to: page(4))
        #expect(reading.markedTo == 30)
        reading.turn(from: 31, to: page(5))
        #expect(reading.markedTo == 40)
    }

    @Test func turningBackNeverMovesThePlace() {
        var reading = share()
        reading.turn(from: 21, to: page(4))
        reading.turn(from: 31, to: page(3))
        #expect(reading.markedTo == 30)
        reading.turn(from: 21, to: page(2))
        #expect(reading.markedTo == 30)
        #expect(reading.place == 11)
    }

    @Test func afterAJumpAheadATurnMarksNothing() {
        var reading = share()
        reading.jump(to: 41)
        reading.turn(from: 41, to: page(6))
        #expect(reading.markedTo == nil)
        #expect(reading.leftAt == 21, "the way back stays while the pages skipped are not read")

        reading.stop(at: 52)
        #expect(reading.markedTo == 52)
    }

    @Test func afterTheWayBackTurnsMarkAgain() {
        var reading = share()
        reading.jump(to: 41)
        reading.turn(from: 41, to: page(6))
        reading.goBack()
        #expect(reading.place == 21)
        reading.turn(from: 21, to: page(4))
        #expect(reading.markedTo == 30)
        #expect(reading.leftAt == nil)
    }

    @Test func afterATouchOnAnAyahTurnsGoOnFromIt() {
        var reading = share()
        reading.jump(to: 41)
        reading.stop(at: 43)
        reading.turn(from: 41, to: page(6))
        #expect(reading.markedTo == 50)
    }

    @Test func thePlaceOfAPageStaysInsideTheReading() {
        var reading = MushafReading(at: 25, share: .init(ayat: Array(15 ... 55), first: 25))
        reading.turn(from: 21, to: page(2))
        #expect(reading.place == 15)
        reading.turn(from: 11, to: page(3))
        reading.turn(from: 21, to: page(4))
        #expect(reading.markedTo == 30)
    }

    @Test func onlyWhatTheReadingHoldsCanBeGoneTo() {
        var reading = share()
        #expect(reading.holds(1) && reading.holds(60) && !reading.holds(61))
        reading.jump(to: 61)
        #expect(reading.place == 21)
        #expect(MushafReading(at: 1).holds(6236))
    }

    // MARK: - A share, āyah by āyah

    @Test func completingGoesOnAndEndsAfterTheLast() {
        var reading = share(from: 59)
        reading.complete()
        #expect(reading.markedTo == 59 && reading.place == 60 && !reading.isEnded)
        reading.complete()
        #expect(reading.markedTo == 60 && reading.isEnded)
        let marked = reading.complete()
        #expect(!marked, "nothing is left to mark at the end")
    }

    @Test func anAyahReadEarlierIsOnlyPassed() {
        var reading = share()
        reading.move(to: 19)
        let marked = reading.complete()
        #expect(!marked && reading.markedTo == nil && reading.place == 20)
    }

    @Test func movingMarksNothing() {
        var reading = share()
        reading.move(to: 22)
        reading.rest(at: 45)
        #expect(reading.markedTo == nil && reading.place == 45)
    }

    @Test func aTapReadsUpToAnAyahAndASecondTakesItBack() {
        var reading = share()
        reading.toggle(upTo: 25)
        #expect(reading.isRead(25) && !reading.isRead(26))
        reading.toggle(upTo: 23)
        #expect(reading.markedTo == 22)
        reading.toggle(upTo: 60)
        #expect(reading.isEnded)
        reading.toggle(upTo: 60)
        #expect(!reading.isEnded && reading.markedTo == 59)
    }

    @Test func whatWasReadElsewhereIsFollowed() {
        var reading = share()
        reading.follow(40)
        #expect(reading.readTo == 40)
    }

    // MARK: - The end

    @Test func theEndReadsNothingByItselfAndDoneReadsAll() {
        var reading = share()
        reading.end()
        #expect(reading.isEnded && reading.markedTo == nil)
        reading.leaveEnd()
        #expect(!reading.isEnded)
        reading.finish()
        #expect(reading.markedTo == 60)
    }

    @Test func readAgainBeginsTheShareEvenWhereItAlreadyStands() {
        var reading = share(from: 60)
        reading.complete()
        #expect(reading.isEnded && reading.place == 60)
        reading.readAgain()
        #expect(!reading.isEnded && reading.markedTo == nil && reading.place == 60)
    }

    @Test func readAgainLeavesNoWayBack() {
        var reading = share()
        reading.jump(to: 60)
        reading.end()
        reading.readAgain()
        #expect(reading.leftAt == nil)
    }

    @Test func readFreelyThereIsNoEnd() {
        var reading = MushafReading(at: 1)
        reading.end()
        #expect(!reading.isEnded)
        reading.complete()
        reading.toggle(upTo: 5)
        #expect(reading.markedTo == nil && !reading.isRead(1))
    }

    // MARK: - Read freely

    @Test func aShortLookKeepsNothingAndReadingOnKeepsThePlace() {
        var reading = MushafReading(at: 21)
        #expect(reading.free.place == nil)
        reading.turn(from: 21, to: page(4))
        #expect(reading.free.place?.ayahID == 31)
    }

    /// Alike by pages, by lines and scrolled.
    @Test(arguments: [false, true]) func aJumpKeepsThePlaceLeft(byPages: Bool) {
        func readOn(_ reading: inout MushafReading, from left: Int, to number: Int) {
            if byPages {
                reading.turn(from: left, to: page(number))
            } else {
                reading.rest(at: page(number).lowerBound)
            }
        }
        var reading = MushafReading(at: 21)
        readOn(&reading, from: 21, to: 4)
        let left = reading.free.place
        reading.jump(to: 91)
        #expect(reading.free.place == nil, "only looked at so far")
        readOn(&reading, from: 91, to: 11)
        #expect(reading.free.place?.ayahID == 101)
        #expect(reading.free.place?.id != left?.id)
    }

    @Test func aJumpToAKeptPlaceGoesOnWithIt() {
        let kept = RecentPlace(ayahID: 95)
        var reading = MushafReading(at: 21)
        reading.jump(to: 91, keptThere: kept)
        reading.turn(from: 91, to: page(11))
        #expect(reading.free.place?.id == kept.id)
    }

    @Test func aPageTurnedAfterAJumpForgetsTheWayBack() {
        var reading = MushafReading(at: 21)
        reading.jump(to: 91)
        #expect(reading.leftAt == 21)
        reading.turn(from: 91, to: page(11))
        #expect(reading.leftAt == nil)
    }

    // MARK: - Looked up

    @Test func aLookKeepsNoPlaceUntilOneIsMarked() {
        var reading = MushafReading(at: 25, lookingUp: 25 ... 26)
        reading.turn(from: 21, to: page(4))
        reading.rest(at: 45)
        #expect(reading.free.place == nil)
        reading.stop(at: 45)
        reading.turn(from: 41, to: page(6))
        #expect(reading.free.place?.ayahID == 45)
    }

    @Test func aMarkedPlaceIsLeftByScrollingAndNotByTurningPages() {
        let kept = RecentPlace(ayahID: 25, isMarked: true)
        var paged = MushafReading(at: 21, goingOnFrom: kept)
        paged.turn(from: 21, to: page(4))
        #expect(paged.free.place?.ayahID == 25 && paged.free.place?.isMarked == true)

        var scrolled = MushafReading(at: 25, goingOnFrom: kept)
        scrolled.rest(at: 25)
        #expect(scrolled.free.place?.isMarked == true, "nobody moved")
        scrolled.rest(at: 45)
        #expect(scrolled.free.place?.ayahID == 45 && scrolled.free.place?.isMarked == false)
        #expect(scrolled.free.place?.id == kept.id)
    }

    @Test func whatWasLookedUpStandsOutUntilTheReaderMovesOffIt() {
        var paged = MushafReading(at: 25, lookingUp: 25 ... 35)
        paged.turn(from: 21, to: page(4))
        #expect(paged.lookedUp != nil)
        paged.turn(from: 31, to: page(5))
        #expect(paged.lookedUp == nil)

        var scrolled = MushafReading(at: 1)
        scrolled.jump(to: 91, finding: "rain")
        #expect(scrolled.lookedUp == .init(ayat: 91 ... 91, typed: "rain"))
        scrolled.rest(at: 91)
        #expect(scrolled.lookedUp != nil)
        scrolled.rest(at: 94)
        #expect(scrolled.lookedUp == nil)
    }

    @Test func theWayBackBringsBackWhatWasLookedUpThere() {
        var reading = MushafReading(at: 25, lookingUp: 25 ... 26)
        reading.jump(to: 91)
        #expect(reading.lookedUp == nil)
        reading.goBack()
        #expect(reading.lookedUp?.ayat == 25 ... 26 && reading.place == 25)
    }

    @Test func aWordFoundOnTheOpenPageTurnsNothing() {
        var reading = MushafReading(at: 21)
        reading.find(27, typed: "rain")
        #expect(reading.place == 21 && reading.leftAt == nil && reading.lookedUp?.ayat == 27 ... 27)
    }
}
