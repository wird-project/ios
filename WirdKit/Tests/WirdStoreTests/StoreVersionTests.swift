import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct StoreVersionTests {
    /// Build 6 kept one thing more than build 8, and SwiftData knows neither by name.
    @Test(arguments: [6, 8, 9]) func aStoreOfAnOlderBuildOpensWithAllItHeld(_ build: Int) throws {
        let context = try ModelContext(Self.openStore(of: build))
        let store = stores(over: context)

        #expect(store.prayer.parameters == Build8.prayerParameters)
        #expect(store.library.ownCollections == Build8.collections)
        for (collection, programs) in zip(Build8.collections, Build8.programs) {
            #expect(store.library.ownPrograms(in: collection.id) == programs)
        }
        #expect(store.myWird.entries == (build == 9 ? Build9.entries : Build8.entries))
        #expect(store.sittings.kept(limit: 10).sittings == Build8.sittings)
        #expect(store.notes.sets == Build8.noteSets)
        #expect(store.notes.notes(in: Build8.noteSets[0].id) == Build8.notes)
        #expect(store.places.bookmarks == Build8.bookmarks)
        #expect(store.places.recentPlaces == [Build8.recentPlaces[0]], "the newest place alone")
        #expect(store.library.chosenPictures == Build8.chosenPictures)
        #expect(store.library.photos == Build8.photos)
    }

    @Test(arguments: [6, 8, 9]) func theSittingsOfAnOlderBuildAreGivenWhenTheyWereOpenedLast(_ build: Int) throws {
        let context = try ModelContext(Self.openStore(of: build))
        _ = stores(over: context)

        let rows = try context.fetch(FetchDescriptor<RecitationRow>())
        #expect(rows.count == Build8.sittings.count)
        for sitting in Build8.sittings {
            #expect(rows.first { $0.id == sitting.id }?.lastOpenedAt == sitting.lastOpenedAt)
        }
    }

    @Test func aProgramDeletedInBuild9CanBeHadBack() throws {
        let store = try stores(over: ModelContext(Self.openStore(of: 9)))
        #expect(store.library.lastDeleted(in: Build8.collections[0].id) == Build9.deletedProgram)
    }

    private static func openStore(of build: Int) throws -> ModelContainer {
        let kept = try #require(
            Bundle.module.url(forResource: "build-\(build)", withExtension: "store", subdirectory: "Fixtures")
        )
        let copy = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        try FileManager.default.copyItem(at: kept, to: copy)
        return try UserDatabase.modelContainer(ModelConfiguration(url: copy, cloudKitDatabase: .none))
    }
}
