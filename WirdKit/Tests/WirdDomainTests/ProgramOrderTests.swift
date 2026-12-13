import Foundation
import Testing
import WirdDomain

struct ProgramOrderTests {
    private let first = UUID()
    private let second = UUID()
    private let third = UUID()
    private let fourth = UUID()

    @Test func aCompleteListIsTakenAsGiven() {
        #expect(
            ProgramOrder.rearranging([third, first, second], in: [first, second, third])
                == [third, first, second]
        )
    }

    @Test func anUnnamedIdKeepsItsOwnPlace() {
        #expect(
            ProgramOrder.rearranging([fourth, first, third], in: [first, second, third, fourth])
                == [fourth, second, first, third]
        )
    }

    @Test func idsItDoesNotKnowAreIgnored() {
        #expect(ProgramOrder.rearranging([UUID(), second], in: [first, second]) == [first, second])
    }

    @Test func aRepeatedIdMovesOnlyOnce() {
        #expect(
            ProgramOrder.rearranging([third, third, first], in: [first, second, third])
                == [third, second, first]
        )
    }
}
