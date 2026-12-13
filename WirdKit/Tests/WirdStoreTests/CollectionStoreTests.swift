import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// What the reader wrote comes back, and what an editor writes back onto it.
@MainActor
struct CollectionStoreTests {

    // MARK: - A Collection's colour

    @Test func aNewCollectionWearsTheFirstColourTheOthersDoNot() throws {
        let (store, context) = try freshStore()
        let first = try #require(store.library.createCollection(name: "One", summary: nil, colour: .henna))
        _ = try #require(store.library.createCollection(name: "Two", summary: nil))
        store.library.renameCollection(first, name: "One", summary: nil, colour: .olive)

        let colours = stores(over: context).library.ownCollections.map(\.colour)
        #expect(colours == [.olive, .rosewood])
    }

    // MARK: - Reading them all

    @Test func everyProgramComesInItsCollectionsOrderWithItsPracticesFromOneReadOfEach() throws {
        let log = LogBook()
        let (store, _) = try freshStore(logger: log)
        for collection in ["One", "Two", "Three"] {
            let collectionID = try #require(store.library.createCollection(name: collection, summary: nil))
            for program in ["first", "second"] {
                let name = "\(collection) \(program)"
                let programID = try #require(store.library.addProgram(
                    to: collectionID,
                    name: name,
                    schedule: dailyFixture
                ))
                store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: nil)
            }
        }
        let before = log.debugs.count

        store.library.renameCollection(store.library.ownCollections[0].id, name: "Uno", summary: nil)

        let programs = store.library.ownPrograms

        #expect(programs.map(\.name) == [
            "One first", "One second", "Two first", "Two second", "Three first", "Three second",
        ])
        #expect(programs.allSatisfy { $0.practices.count == 1 })
        #expect(log.debugs.count - before == 4, "the row changed, then Collections, Programs and Practices, once each")
    }

    // MARK: - What an editor writes back

    @Test func rewritingAProgramReplacesItsNameDescriptionAndSchedule() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "First", schedule: dailyFixture))

        try store.edit(programID) {
            ($0.name, $0.summary, $0.schedule) = ("Second", "Why I read it", weeklyFixture)
        }

        let program = try #require(
            stores(over: context).library.ownPrograms.first
        )
        #expect(program.name == "Second")
        #expect(program.summary == "Why I read it")
        #expect(program.schedule == weeklyFixture)
    }

    @Test func aProgramWithNoSetTimeIsKeptUntimedAndSwitchesBackToASchedule() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "When I travel", schedule: nil))

        #expect(try #require(Self.kept(in: context)).isUntimed, "no set time came back with a schedule")

        try store.edit(programID) { $0.schedule = dailyFixture }
        #expect(Self.kept(in: context)?.schedule == dailyFixture)

        try store.edit(programID) { $0.isTimed = false }
        #expect(try #require(Self.kept(in: context)).isUntimed)
    }

    private static func kept(in context: ModelContext) -> Program? {
        stores(over: context).library.ownPrograms.first
    }

    @Test func aScheduleThatOpensNoWindowIsRefusedAsTheBuildRefusesIt() throws {
        let (store, _) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let opensNone = Schedule(resets: .daily, daily: nil)

        #expect(store.library.addProgram(to: collectionID, name: "Never", schedule: opensNone) == nil)

        let programID = try #require(store.library.addProgram(to: collectionID, name: "Kept", schedule: dailyFixture))
        #expect(try store.edit(programID) { $0.schedule = opensNone } == nil)
        #expect(store.library.ownPrograms.map(\.schedule) == [dailyFixture])
    }

    @Test func rewritingAPracticeReplacesItsSelectionAndGoalAndLeavesProofEmpty() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let practiceID = try #require(
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: 1, open: true))
        )

        try store.edit(programID) {
            $0.change(Practice(id: practiceID, selection: .quranSurah(surahID: 112), goal: nil, proof: []))
        }

        let practice = try #require(
            stores(over: context).library.ownPrograms.first?.practices.first
        )
        #expect(practice.selection == .quranSurah(surahID: 112))
        #expect(practice.goal == nil)
        #expect(practice.proof.isEmpty)
    }

    @Test func aCollectionMustHaveAName() throws {
        let (store, _) = try freshStore()
        #expect(store.library.createCollection(name: " ", summary: nil) == nil)

        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        store.library.renameCollection(collectionID, name: "", summary: nil)
        #expect(store.library.ownCollections.map(\.name) == ["Mine"])
    }

    @Test func everyWayOfCountingComesBackAsItWasSet() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let goals: [Goal?] = [nil, .counted, Goal(count: 33, open: false), Goal(count: 33, open: true)]
        for goal in goals {
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: goal)
        }

        let reopened = stores(over: context)
        #expect(reopened.library.ownPrograms.first?.practices.map(\.goal) == goals)
    }

    @Test func aReadingKeepsItsOneShareAndEverythingElseIsRefused() throws {
        let (store, context) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let juz = Share(amount: 1, unit: .juz)
        let whole = Selection.quranJuzRange(startJuzID: 1, count: 30)

        let daily = try #require(store.library.addProgram(
            to: collectionID,
            name: "Daily",
            schedule: dailyFixture,
            isReading: true
        ))
        #expect(store.library.addPractice(to: daily, selection: whole, goal: nil, share: juz) == nil)

        let other = try #require(store.library.addProgram(to: collectionID, name: "Other", schedule: weeklyFixture))
        #expect(store.library.addPractice(to: other, selection: whole, goal: nil, share: juz) == nil)

        let weekly = try #require(store.library.addProgram(
            to: collectionID,
            name: "Weekly",
            schedule: weeklyFixture,
            isReading: true
        ))
        #expect(store.library.addPractice(to: weekly, selection: .dhikr(dhikrID: 15), goal: nil, share: juz) == nil)
        let reading = try #require(store.library.addPractice(to: weekly, selection: whole, goal: nil, share: juz))
        #expect(store.library.addPractice(to: weekly, selection: .dhikr(dhikrID: 15), goal: nil) == nil)
        #expect(try store.edit(weekly) { $0.practices[0].goal = .counted } == nil)
        #expect(try store.edit(weekly) { $0.schedule = dailyFixture } == nil)

        let reopened = stores(over: context)
        let kept = try #require(reopened.library.ownPrograms(in: collectionID).first { $0.id == weekly })
        #expect(kept.schedule == weeklyFixture)
        #expect(kept.isReading)
        #expect(kept.practices == [Practice(id: reading, selection: whole, goal: nil, share: juz, proof: [])])
    }

    @Test func takingAProgramsTimeAwayTakesTheHoursAndTheReminderOfItsEntries() throws {
        let (store, _) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programID = try #require(store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture))
        let entry = store.myWird.add(programID)
        store.myWird.setTime(dailyFixture.daily, for: entry.id)
        store.myWird.setReminder(Reminder(first: 0), for: entry.id)

        try store.edit(programID) { $0.isTimed = false }
        #expect(store.myWird.entries == [entry])
    }

    // MARK: - What the reader wrote comes back

    @Test func aCollectionsProgramsComeBackWithoutAnyOthers() throws {
        let (store, _) = try freshStore()
        let mine = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let theirs = try #require(store.library.createCollection(name: "Theirs", summary: nil))
        store.library.addProgram(to: mine, name: "In mine", schedule: dailyFixture)
        store.library.addProgram(to: theirs, name: "In theirs", schedule: dailyFixture)

        #expect(store.library.ownPrograms(in: mine).map(\.name) == ["In mine"])
        #expect(store.library.ownPrograms(in: theirs).map(\.name) == ["In theirs"])
        #expect(store.library.ownPrograms.count == 2)
    }

    @Test func aCollectionRoundTripsWithItsProgramAndItsPractice() throws {
        let (store, context) = try freshStore()

        let collectionID = try #require(store.library.createCollection(
            name: "My evening",
            summary: "What I read after Maghrib"
        ))
        let programID = try #require(store.library.addProgram(
            to: collectionID,
            name: "After Maghrib",
            schedule: dailyFixture
        ))
        let practiceID = try #require(
            store.library.addPractice(to: programID, selection: .dhikr(dhikrID: 15), goal: Goal(count: 1, open: true))
        )

        let reopened = stores(over: context)
        let collection = try #require(reopened.library.ownCollections.first)
        let program = try #require(reopened.library.ownPrograms.first)
        let practice = try #require(program.practices.first)

        #expect(collection.id == collectionID)
        #expect(collection.name == "My evening")
        #expect(collection.summary == "What I read after Maghrib")
        #expect(program.id == programID)
        #expect(program.name == "After Maghrib")
        #expect(program.schedule == dailyFixture)
        #expect(practice.id == practiceID)
        #expect(practice.selection == .dhikr(dhikrID: 15))
        #expect(
            practice.goal == Goal(count: 1, open: true),
            "a new Practice starts at a target of one it may continue past"
        )
        #expect(practice.proof.isEmpty, "an empty proof is what tells a reader's own Practice from a prescribed one")
    }

    @Test func renamingACollectionKeepsItsProgramsAndItsIdentity() throws {
        let (store, _) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        store.library.addProgram(to: collectionID, name: "Mine", schedule: dailyFixture)

        store.library.renameCollection(collectionID, name: "Renamed", summary: "Now it says something")

        #expect(store.library.ownCollections.map(\.id) == [collectionID])
        #expect(store.library.ownCollections.first?.name == "Renamed")
        #expect(store.library.ownCollections.first?.summary == "Now it says something")
        #expect(store.library.ownPrograms.count == 1)
    }

    // MARK: - Order

    @Test func programsAndPracticesRearrangeAmongThePlacesTheyHold() throws {
        let (store, _) = try freshStore()
        let collectionID = try #require(store.library.createCollection(name: "Mine", summary: nil))
        let programs = try (1 ... 3).map { index in
            try #require(store.library.addProgram(to: collectionID, name: "Program \(index)", schedule: dailyFixture))
        }
        let practices = try (1 ... 3).map { index in
            try #require(store.library.addPractice(to: programs[0], selection: .dhikr(dhikrID: index), goal: nil))
        }

        store.library.reorderPrograms([programs[2], programs[0], programs[1]], in: collectionID)
        try store.edit(programs[0]) { $0.practices = [$0.practices[2], $0.practices[0], $0.practices[1]] }

        let byID = Dictionary(uniqueKeysWithValues: store.library.ownPrograms.map { ($0.id, $0) })

        #expect([programs[2], programs[0], programs[1]].map { byID[$0]?.position } == [0, 1, 2])
        #expect(byID[programs[0]]?.practices.map(\.id) == [practices[2], practices[0], practices[1]])
    }

    @Test func aProgramMovedToAnotherCollectionStandsLastThere() throws {
        let (store, _) = try freshStore()
        let old = try #require(store.library.createCollection(name: "From", summary: nil))
        let new = try #require(store.library.createCollection(name: "To", summary: nil))
        let staying = try #require(store.library.addProgram(to: new, name: "Already there", schedule: nil))
        let moving = try #require(store.library.addProgram(to: old, name: "Moving", schedule: nil))

        try store.edit(moving) { $0.collectionID = new }

        #expect(store.library.ownPrograms(in: old).isEmpty)
        #expect(store.library.ownPrograms(in: new).map(\.id) == [staying, moving])
    }
}
