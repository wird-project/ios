import Foundation
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// Edit My Wird before Done.
@MainActor
struct MyWirdDraftTests {
    private let entries: [MyWirdEntry]

    init() {
        let app = AppModels.bundledPreview(language: .english)
        [1001, 2701, 6801, 12901].forEach { app.stores.myWird.add(.shipped($0)) }
        entries = app.stores.myWird.programs
    }

    @Test func movingAGroupLeavesTheOthersWhereTheyAre() {
        var draft = MyWirdDraft(entries)
        #expect(!draft.hasChanges)
        let group = [entries[0], entries[2], entries[3]]
        draft.move(group, from: [2], to: 0)
        #expect(draft.entries.map(\.id) == [entries[3], entries[1], entries[0], entries[2]].map(\.id))
        #expect(draft.hasChanges)
    }

    @Test func aRemovalGivesTheOneThatStandsInItsPlace() {
        var draft = MyWirdDraft(entries)
        let group = [entries[0], entries[2], entries[3]]
        #expect(draft.remove(entries[0], from: group) == entries[2].id)
        #expect(draft.remove(entries[3], from: [entries[2], entries[3]]) == entries[2].id)
        #expect(draft.remove(entries[2], from: [entries[2]]) == nil)
        #expect(draft.entries.map(\.id) == [entries[1].id] && draft.removed?.id == entries[2].id)
    }

    @Test func otherHoursAreAChangeAndTheSameOnesAreNot() {
        var draft = MyWirdDraft(entries)
        var morning = entries[1]
        draft.change(morning)
        #expect(!draft.hasChanges)
        morning.entry.reminder = Reminder(first: -15)
        draft.change(morning)
        #expect(draft.hasChanges && draft.entries[1].entry.reminder == Reminder(first: -15))
    }
}
