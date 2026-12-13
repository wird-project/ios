import Foundation
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct QuranStoreTests {
    @Test func aNewBookmarkGoesOnTopAndTheReadersOrderStays() throws {
        let store = try freshStore().store
        let first = store.places.addBookmark(at: 1001)
        let second = store.places.addBookmark(at: 2142)
        #expect(store.places.bookmarks.map(\.id) == [second.id, first.id])

        store.places.reorderBookmarks([first.id, second.id])
        let third = store.places.addBookmark(at: 36001)
        #expect(store.places.bookmarks.map(\.ayahID) == [36001, 1001, 2142])

        store.places.removeBookmark(third.id)
        #expect(store.places.bookmarks.map(\.ayahID) == [1001, 2142])
    }

    @Test func aRemovedBookmarkComesBackWhereItWas() throws {
        let store = try freshStore().store
        [2142, 1001, 36001].forEach { store.places.addBookmark(at: $0) }
        let middle = store.places.bookmarks[1]

        store.places.removeBookmark(middle.id)
        store.places.restoreBookmark(middle)
        store.places.restoreBookmark(middle)
        #expect(store.places.bookmarks.map(\.ayahID) == [36001, 1001, 2142])

        store.places.removeBookmark(middle.id)
        store.places.reorderBookmarks(store.places.bookmarks.map(\.id))
        store.places.restoreBookmark(middle)
        #expect(store.places.bookmarks.count == 3)
        #expect(Set(store.places.bookmarks.map(\.position)).count == 3)
    }

    @Test func aBookmarkPutBackWhereAnotherNowStandsGoesBeforeIt() throws {
        let store = try freshStore().store
        [2142, 1001, 36001].forEach { store.places.addBookmark(at: $0) }
        store.places.reorderBookmarks(store.places.bookmarks.map(\.id))
        let middle = store.places.bookmarks[1]

        store.places.removeBookmark(middle.id)
        store.places.reorderBookmarks(store.places.bookmarks.map(\.id))
        store.places.restoreBookmark(middle)

        #expect(store.places.bookmarks.map(\.ayahID) == [36001, 1001, 2142])
        #expect(store.places.bookmarks.map(\.position) == [0, 1, 2])
    }

    @Test func elevenPlacesAreKeptAndTheTenthComesBackWithAMarkTakenBack() throws {
        let store = try freshStore().store
        let start = Date(timeIntervalSince1970: 1_787_100_000)
        let places = (1 ... 12).map { RecentPlace(ayahID: $0 * 1000 + 1, leftAt: start.addingTimeInterval(Double($0))) }
        places.forEach(store.places.keepPlace)
        #expect(store.places.recentPlaces.map(\.ayahID) == (2 ... 12).reversed().map { $0 * 1000 + 1 })

        var reading = FreeReading(goingOnFrom: places[4])
        reading.move(to: 5006, at: start.addingTimeInterval(60))
        try store.places.keepPlace(#require(reading.place))
        #expect(store.places.recentPlaces.count == 11)
        #expect(store.places.recentPlaces.first?.ayahID == 5006)

        store.places.removePlace(places[4].id)
        #expect(store.places.recentPlaces.count == 10)
    }
}
