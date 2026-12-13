import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// What a deletion reaches, and what it leaves standing.
@MainActor
struct AuthoringDeleteTests {
    @Test func deletingACollectionTakesEverythingThatHungFromIt() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let practiceID = try #require(
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: 1, open: true))
        )

        store.myWird.add(.shipped(101))
        store.myWird.add(programID)
        say(practiceID, of: programID, in: store)

        store.library.deleteCollection(collectionID)

        #expect(store.library.ownCollections.isEmpty)
        #expect(store.library.ownPrograms.isEmpty)
        #expect(
            store.myWird.entries.map(\.programID) == [.shipped(101)],
            "a shipped Program's entry is untouched by the cascade"
        )
        #expect(try count(of: CustomProgram.self, in: context) == 0)
        #expect(try count(of: CustomPractice.self, in: context) == 0)
        #expect(try count(of: RecitationRow.self, in: context) == 0)
        #expect(try count(of: PracticeProgressRow.self, in: context) == 0)
    }

    @Test func deletingACustomProgramTakesItsSittingsEvenWhereTheReaderHadRemovedItsEntry() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let practiceID = try #require(
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: 1, open: true))
        )

        let entry = store.myWird.add(programID)
        say(practiceID, of: programID, in: store)
        store.myWird.remove(entry.id)

        store.library.deleteProgram(programID)

        #expect(try count(of: EntryRow.self, in: context) == 0)
        #expect(try count(of: RecitationRow.self, in: context) == 0)
        #expect(try count(of: PracticeProgressRow.self, in: context) == 0)
    }

    @Test func aProgramDeletedForNowIsGoneEverywhereAndComesBackWithAllThatHangsFromIt() throws {
        let (store, context) = try freshStore()
        let collection = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programs = try ["First", "Second"].map {
            try #require(store.library.addProgram(to: collection, name: $0, schedule: dailyFixture))
        }
        let practice = try #require(
            store.library.addPractice(to: programs[0], selection: .dhikr(dhikrID: 15), goal: nil)
        )
        let entry = store.myWird.add(programs[0], reminder: Reminder())
        say(practice, of: programs[0], in: store)
        let before = store.library.ownPrograms

        programs.forEach(store.library.deleteForNow)
        #expect(store.library.ownPrograms.isEmpty && store.library.ownPrograms(in: collection).isEmpty)
        #expect(store.myWird.programs.isEmpty)
        #expect(store.library.lastDeleted(in: collection) == programs[1])

        store.library.undelete(programs[1])
        #expect(store.library.lastDeleted(in: collection) == programs[0])
        store.library.undelete(programs[0])
        #expect(store.library.lastDeleted(in: collection) == nil)
        #expect(store.library.ownPrograms == before)
        #expect(store.myWird.programs.map(\.entry) == [entry])
        #expect(try count(of: RecitationRow.self, in: context) == 1)
    }

    @Test func whatWasDeletedForNowIsDeletedForGoodOnceThatIsFinished() throws {
        let (store, context) = try freshStore()
        let collections = try ["Mine", "Travel"].map {
            try #require(store.library.createCollection(name: $0, summary: nil))
        }
        let programs = try collections.map {
            try #require(store.library.addProgram(to: $0, name: "Evening", schedule: dailyFixture))
        }
        let kept = try #require(store.library.addProgram(to: collections[0], name: "Kept", schedule: nil))
        store.myWird.add(programs[0])
        programs.forEach(store.library.deleteForNow)

        store.library.finishDeleting(in: collections[0])
        #expect(store.library.lastDeleted(in: collections[0]) == nil)
        #expect(store.library.lastDeleted(in: collections[1]) == programs[1], "another Collection's can still be had")
        #expect(try count(of: EntryRow.self, in: context) == 0)

        stores(over: context).library.finishDeleting()
        #expect(try context.fetch(FetchDescriptor<CustomProgram>()).map(\.contentID) == [kept])
    }

    @Test func deletingOneProgramLeavesItsSiblingStanding() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let doomed = try #require(store.library.addProgram(to: collectionID, name: "Doomed", schedule: dailyFixture))
        let kept = try #require(store.library.addProgram(to: collectionID, name: "Kept", schedule: dailyFixture))
        store.library.addPractice(to: doomed, selection: .dhikr(dhikrID: 15), goal: nil)
        store.library.addPractice(to: kept, selection: .dhikr(dhikrID: 16), goal: nil)

        store.library.deleteProgram(doomed)

        #expect(store.library.ownPrograms.map(\.id) == [kept])
        #expect(try count(of: CustomPractice.self, in: context) == 1)
        #expect(store.library.ownCollections.count == 1)
    }

    private func say(_ practiceID: ContentID, of programID: ContentID, in store: UserStores) {
        let practices = store.library.ownPrograms.first { $0.id == programID }?.practices ?? []
        store.sittings.record(
            .setCompleted(true), on: practiceID, of: practices, in: Sitting(
                saying: practices,
                in: period(of: programID)
            )
        )
    }
}
