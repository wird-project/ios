import Testing
import WirdDomain
@testable import WirdStore

/// Deleting leaves gaps, so the last place is not the number of things there are.
@MainActor
struct LastPlaceTests {
    @Test func whatIsMadeAfterDeletionsComesLast() throws {
        let (store, _) = try freshStore()
        let library = store.library
        let collections = try (1 ... 3).map { try #require(library.createCollection(name: "\($0)", summary: nil)) }
        collections.prefix(2).forEach(library.deleteCollection)
        library.createCollection(name: "New", summary: nil)
        #expect(library.ownCollections.map(\.name) == ["3", "New"])

        let programs = try (1 ... 3).map {
            try #require(library.addProgram(to: collections[2], name: "\($0)", schedule: dailyFixture))
        }
        programs.prefix(2).forEach(library.deleteProgram)
        library.addProgram(to: collections[2], name: "New", schedule: dailyFixture)
        #expect(library.ownPrograms(in: collections[2]).map(\.name) == ["3", "New"])

        let practices = try (1 ... 3).map {
            try #require(library.addPractice(to: programs[2], selection: .dhikr(dhikrID: $0), goal: nil))
        }
        try store.edit(programs[2]) { draft in practices.prefix(2).forEach { draft.remove($0) } }
        library.addPractice(to: programs[2], selection: .dhikr(dhikrID: 4), goal: nil)
        #expect(library.ownPrograms(in: collections[2])[0].practices.map(\.selection) == [
            .dhikr(dhikrID: 3), .dhikr(dhikrID: 4),
        ])
    }

    @Test func aMovedProgramAndACopyComeLastInACollectionWithAGap() throws {
        let (store, _) = try freshStore()
        let library = store.library
        let one = try #require(library.createCollection(name: "One", summary: nil))
        let two = try #require(library.createCollection(name: "Two", summary: nil))
        let moved = try #require(library.addProgram(to: one, name: "Moved", schedule: dailyFixture))
        let programs = try (1 ... 3).map {
            try #require(library.addProgram(to: two, name: "\($0)", schedule: dailyFixture))
        }
        programs.prefix(2).forEach(library.deleteProgram)

        try store.edit(moved) { $0.collectionID = two }
        let original = try #require(library.ownPrograms.first)
        library.save(library.draft(copying: original, named: "Copy"), firstCollectionNamed: "")

        #expect(library.ownPrograms(in: two).map(\.name) == ["3", "Moved", "Copy"])
    }

    @Test func aNewSetComesLastAfterDeletions() throws {
        let (store, _) = try freshStore()
        let sets = ["First", "Second", "Third"].map(store.notes.createSet)
        sets.prefix(2).forEach(store.notes.deleteSet)

        store.notes.createSet(name: "New")

        #expect(store.notes.sets.map(\.name) == ["Third", "New"])
    }
}
