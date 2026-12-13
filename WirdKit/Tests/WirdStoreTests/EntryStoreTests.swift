import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

@MainActor
struct EntryStoreTests {
    @Test func anEntryIsAddedAtTheEndAndOneProgramMayHaveTwo() throws {
        let (store, _) = try freshStore()
        let first = store.myWird.add(.shipped(2701))
        store.myWird.add(.shipped(101))
        let second = store.myWird.add(.shipped(2701))

        #expect(store.myWird.entries.map(\.programID) == [.shipped(2701), .shipped(101), .shipped(2701)])
        #expect(store.myWird.entries.map(\.position) == [0, 1, 2])

        store.myWird.remove(first.id)
        #expect(store.myWird.entries.map(\.id).contains(second.id), "taking one away took its twin with it")
        #expect(store.myWird.entries.count == 2)
    }

    @Test func aRemovedEntryIsPutBackWithItsPlaceItsHoursAndItsReminder() throws {
        let (store, context) = try freshStore()
        let ids = [101, 2501, 2701].map { store.myWird.add(.shipped($0)).id }
        store.myWird.setTime(Self.hours, for: ids[1])
        store.myWird.setReminder(Reminder(first: -10), for: ids[1])
        let whole = store.myWird.entries

        store.myWird.remove(ids[1])
        #expect(store.myWird.entries.map(\.id) == [ids[0], ids[2]])
        store.myWird.undoRemoval()
        store.myWird.undoRemoval()

        #expect(stores(over: context).myWird.entries == whole)
    }

    @Test func aRemovedEntryComesBackBeforeWhatTookItsPlace() throws {
        let (store, _) = try freshStore()
        let ids = [101, 2501, 2701].map { store.myWird.add(.shipped($0)).id }

        store.myWird.remove(ids[1])
        store.myWird.reorder([ids[2], ids[0]])
        #expect(store.myWird.broughtBack == nil)
        store.myWird.undoRemoval()

        #expect(store.myWird.broughtBack == ids[1])
        #expect(store.myWird.entries.map(\.id) == [ids[2], ids[1], ids[0]])
        #expect(Set(store.myWird.entries.map(\.position)).count == 3)
    }

    @Test func aProgramAddedAgainBeforeThePageIsLeftIsBackAsItWas() throws {
        let (store, _) = try freshStore()
        let ids = [101, 2501, 2701].map { store.myWird.add(.shipped($0), reminder: Reminder(first: -10)).id }
        store.myWird.setTime(Self.hours, for: ids[0])
        let whole = store.myWird.entries
        #expect(!store.myWird.canUndoRemoval)

        store.myWird.remove(ids[0])
        store.myWird.remove(ids[1])
        store.myWird.add(.shipped(101))
        #expect(store.myWird.entries == [whole[0], whole[2]], "its hours, its reminder or its place are lost")
        store.myWird.undoRemoval()
        #expect(store.myWird.entries == whole && !store.myWird.canUndoRemoval)

        store.myWird.remove(ids[0])
        store.myWird.forgetRemoved()
        #expect(!store.myWird.canUndoRemoval)
        let added = store.myWird.add(.shipped(101))
        #expect(store.myWird.entries.last == added && added.time == nil && added.reminder == nil)
    }

    @Test func theReadersHoursSurviveTheNextReadAndCanBeTakenBack() throws {
        let (store, context) = try freshStore()
        let entry = store.myWird.add(.shipped(2701))

        store.myWird.setTime(Self.hours, for: entry.id)
        #expect(stores(over: context).myWird.entries.first?.time == Self.hours)

        store.myWird.setTime(nil, for: entry.id)
        #expect(store.myWird.entries == [entry])
    }

    @Test func reorderingRewritesPositionsAndIgnoresWhatItDoesNotKnow() throws {
        let (store, _) = try freshStore()
        let ids = [101, 2501, 2701].map { store.myWird.add(.shipped($0)).id }

        store.myWird.reorder([ids[2], ids[0], ids[1]])
        #expect(store.myWird.entries.map(\.id) == [ids[2], ids[0], ids[1]])
        #expect(store.myWird.entries.map(\.position) == [0, 1, 2])

        store.myWird.reorder([UUID(), ids[0]])
        #expect(store.myWird.entries.map(\.id) == [ids[2], ids[0], ids[1]])
    }

    @Test func theReadersReminderAndItsRemovalBothSurviveTheNextReadOfTheStore() throws {
        let (store, context) = try freshStore()
        let target = store.myWird.add(.shipped(101))
        let reminder = Reminder(
            first: -20,
            second: -5,
            isQuiet: true,
            skipsIfRead: false,
            words: "WHAT THE READER WROTE"
        )

        store.myWird.setReminder(reminder, for: target.id)
        let reopened = try #require(stores(over: context).myWird.entries.first)
        #expect(reopened.reminder == reminder, "the reminder came back exactly as the reader left it")

        store.myWird.setReminder(nil, for: target.id)
        let cleared = try #require(stores(over: context).myWird.entries.first)
        #expect(cleared.reminder == nil, "clearing a reminder leaves the entry none, not an empty one")
    }

    @Test func aShareOpenedIsKeptOnEachEntryOfItsProgramThroughUndo() throws {
        let (store, context) = try freshStore()
        let mine = ["a", "b"].map { _ in store.myWird.add(.shipped(101)) }
        let other = store.myWird.add(.shipped(102))

        store.myWird.keepShareOpened(true, of: .shipped(101))
        let kept = stores(over: context).myWird.entries
        #expect(kept.filter(\.isShareOpened).map(\.id) == mine.map(\.id))

        let opened = try #require(store.myWird.entries.first)
        store.myWird.remove(opened.id)
        store.myWird.undoRemoval()
        #expect(store.myWird.entries.filter(\.isShareOpened).count == 2)

        store.myWird.keepShareOpened(false, of: .shipped(101))
        #expect(store.myWird.entries.filter(\.isShareOpened).isEmpty)
        #expect(store.myWird.entries.contains(other))
    }

    private static let hours = DailyWindow(
        from: AnchoredTime(anchor: .isha, offsetMinutes: 30), until: AnchoredTime(anchor: .fajr, offsetMinutes: 0)
    )
}
