import Foundation
import Testing
import WirdDomain

struct FreeReadingTests {
    @Test func aShortLookKeepsNothing() {
        #expect(FreeReading().place == nil)
    }

    @Test func readingOnMovesTheSamePlace() throws {
        let kept = RecentPlace(ayahID: 2142)
        var reading = FreeReading(goingOnFrom: kept)
        reading.move(to: 2191)
        reading.move(to: 2197)

        let place = try #require(reading.place)
        #expect(place.id == kept.id)
        #expect(place.ayahID == 2197)
    }

    @Test func turningPagesNeverMovesAMark() {
        var reading = FreeReading()
        reading.move(to: 2142)
        reading.mark(2143)
        reading.move(to: 2191)
        #expect(reading.place?.ayahID == 2143)
        #expect(reading.place?.isMarked == true)

        reading.mark(2195)
        #expect(reading.place?.ayahID == 2195)
    }

    @Test func aJumpLeavesThePlaceAndStartsAnotherOnceTheReaderReadsOn() throws {
        let kept = RecentPlace(ayahID: 2142)
        var reading = FreeReading(goingOnFrom: kept)
        reading.jump()
        #expect(reading.place == nil)

        reading.move(to: 36013)
        #expect(try #require(reading.place).id != kept.id)

        reading.goBack()
        #expect(reading.place == kept)
        reading.goBack()
        #expect(reading.place == kept)
    }

    @Test func aJumpToAPageWithAPlaceGoesOnFromIt() {
        let there = RecentPlace(ayahID: 36001)
        var reading = FreeReading(goingOnFrom: RecentPlace(ayahID: 2142))
        reading.jump(to: there)
        reading.move(to: 36013)
        #expect(reading.place?.id == there.id)
    }
}
