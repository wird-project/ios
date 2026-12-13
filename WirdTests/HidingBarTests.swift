import CoreGraphics
import Testing
@testable import Wird

/// When a page's bar goes and comes back.
struct HidingBarTests {
    @Test func itGoesOnTheWayDownAndComesBackOnTheWayUpAndAtTheTop() {
        var bar = HidingBar()
        func shown(at offsets: CGFloat...) -> [Bool] {
            offsets.map {
                bar.scroll(to: $0, top: -100)
                return bar.isShown
            }
        }
        #expect(shown(at: -100, -80, -75) == [true, true, false], "24 points from where it turned")
        #expect(shown(at: 300, 290, 277) == [false, false, false], "a small turn changes nothing")
        #expect(shown(at: 275) == [true])
        #expect(shown(at: 290, 300) == [true, false], "from its last turn, at 275")
        #expect(shown(at: -100) == [true])
    }
}
