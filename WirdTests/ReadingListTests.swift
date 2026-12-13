import CoreGraphics
import Testing
@testable import Wird

struct ReadingListTests {
    private let line = ReadingLine(room: 724, glimpse: 60, rise: 41)

    @Test func aPracticeStandsInTheMiddleOfTheScreenAndDoesNotScroll() {
        #expect(line.top(for: 200) == 221)
        #expect(line.top(for: 500) == 71)
        #expect(line.travel(for: 200) == 0)
    }

    @Test func aLongerPracticeRisesSoTheNextOneIsSeen() {
        #expect(line.top(for: 640) == ReadingLine.underTheBar)
        #expect(line.travel(for: 640) == 0)
    }

    @Test func aPracticeTallerThanTheRoomScrollsUntilTheNextOneIsSeen() {
        #expect(line.top(for: 900) == ReadingLine.underTheBar)
        #expect(line.travel(for: 900) == 260)
    }

    struct Drawn {
        let start: CGFloat, end: CGFloat, velocity: CGFloat, travel: CGFloat
        let step: Int
    }

    @Test(arguments: [
        Drawn(start: 0, end: 50, velocity: 0, travel: 0, step: 1),
        Drawn(start: 0, end: -50, velocity: 0, travel: 0, step: -1),
        Drawn(start: 0, end: 23, velocity: 0.25, travel: 0, step: 1),
        Drawn(start: 0, end: -23, velocity: -0.25, travel: 0, step: -1),
        Drawn(start: 0, end: 40, velocity: 0, travel: 0, step: 0),
        Drawn(start: 0, end: 30, velocity: 0.1, travel: 0, step: 1),
        Drawn(start: 0, end: -30, velocity: -0.1, travel: 0, step: -1),
        Drawn(start: 0, end: 12, velocity: 0.2, travel: 0, step: 0),
        Drawn(start: 0, end: 0, velocity: 1.2, travel: 0, step: 1),
        Drawn(start: 0, end: 0, velocity: 0, travel: 0, step: 0),
        Drawn(start: 0, end: 80, velocity: -0.3, travel: 0, step: 0),
        Drawn(start: 0, end: 400, velocity: 2, travel: 244, step: 0),
        Drawn(start: 100, end: -200, velocity: -2, travel: 244, step: 0),
        Drawn(start: 244, end: 304, velocity: 0, travel: 244, step: 1),
        Drawn(start: 210, end: 270, velocity: 0, travel: 244, step: 1),
        Drawn(start: 150, end: 270, velocity: 0.1, travel: 244, step: 0),
    ])
    func aDragMovesOneStepOnlyFromTheEndItLeaves(_ drag: Drawn) {
        let step = Swipe.step(
            from: drag.start, to: drag.end, velocity: drag.velocity, travel: drag.travel, reach: Reach()
        )
        #expect(step == drag.step)
    }

    @Test func aDragNeedsHalfTheWayToANearPractice() {
        let reach = Reach(back: 80, next: 80)
        #expect(Swipe.step(from: 0, to: 40, velocity: 0, travel: 0, reach: reach) == 1)
        #expect(Swipe.pull(at: 20, travel: 0, reach: reach) == 0.5)
        #expect(Swipe.pull(at: -200, travel: 0, reach: reach) == -1)
    }

    @Test func aPracticeOpensInStepWithTheWholeWayToIt() {
        let reach = Reach(back: 400, next: 200)
        #expect(Swipe.share(of: 294, travel: 244, over: reach) == 0.25)
        #expect(Swipe.share(of: 600, travel: 244, over: reach) == 1)
        #expect(Swipe.share(of: -100, travel: 244, over: reach) == -0.25)
        #expect(Swipe.share(of: 100, travel: 244, over: reach) == 0)
        #expect(Swipe.share(of: 300, travel: 244, over: Reach()) == 0)
    }

    @Test func nothingMovesOrLightsUpWhereThereIsNoPractice() {
        let reach = Reach(back: 0, next: 0)
        #expect(Swipe.step(from: 0, to: 200, velocity: 2, travel: 0, reach: reach) == 0)
        #expect(Swipe.step(from: 0, to: -200, velocity: -2, travel: 0, reach: reach) == 0)
        #expect(Swipe.pull(at: 200, travel: 0, reach: reach) == 0)
        #expect(Swipe.pull(at: -200, travel: 0, reach: reach) == 0)
    }

    @Test func theListGoesWithTheFingerForOneStepAndThenStaysBehindIt() {
        let reach = Reach(back: 100, next: 200)
        #expect(line.seen(440, travel: 244, reach: reach) == 440)
        #expect(line.seen(-100, travel: 244, reach: reach) == -100)
        #expect((444 ..< 500).contains(line.seen(544, travel: 244, reach: reach)))
        #expect((-160 ..< -100).contains(line.seen(-200, travel: 244, reach: reach)))
    }
}
