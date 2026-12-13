import Foundation
import Observation
import SQLite3
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// What the database says when the phone fails it, and what it reads again after a change.
@MainActor
struct DatabaseTests {
    private let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")

    // MARK: - A save that fails

    @Test func aChangeThatCannotBeSavedIsShownSaidAndSavedByTryingAgain() throws {
        let store = try stores(over: file)
        let set = store.notes.createSet(name: "Intentions")
        try run("CREATE TRIGGER failing BEFORE INSERT ON ZNOTEROW BEGIN INSERT INTO nowhere VALUES (1); END")

        store.notes.create(in: set, title: "What the reader wrote", body: "")

        #expect(store.database.trouble == .unsaved)
        #expect(store.notes.notes(in: set).map(\.title) == ["What the reader wrote"], "what was typed went away")

        store.database.save()
        store.database.dismissTrouble()
        #expect(store.database.trouble == .unsaved, "it was said to be kept, and is not")

        try run("DROP TRIGGER failing")
        store.database.save()

        #expect(store.database.trouble == nil)
        #expect(try stores(over: file).notes.notes(in: set).map(\.title) == ["What the reader wrote"])
    }

    // MARK: - A reading that fails

    @Test func whatCannotBeReadIsSaidAndWhatWasShownStays() throws {
        var isBroken = false
        let context = try ModelContext(UserDatabase.modelContainer(ModelConfiguration(
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )))
        let store = UserStores(database: UserDatabase(context: context, logger: LogBook())) {
            if isBroken {
                throw CocoaError(.fileReadCorruptFile)
            }
            return ShippedLibrary(collections: [], programs: [])
        }
        #expect(store.database.trouble == nil)

        isBroken = true
        store.database.readAgain()
        #expect(store.database.trouble == .unread)

        isBroken = false
        store.database.readAgain()
        #expect(store.database.trouble == nil)
    }

    @Test func aStoreThatCannotBeReadIsNotAnEmptyOne() throws {
        let store = try stores(over: file)
        store.myWird.add(.shipped(101))
        let sitting = Sitting(saying: SittingStoreTests.practices, in: period(of: .shipped(101)))
        store.sittings.record(.setCompleted(true), on: .shipped(1), of: sitting.portion, in: sitting)
        try run("ALTER TABLE ZRECITATIONROW RENAME TO GONE")

        #expect(store.sittings.sittings(in: period(of: .shipped(101))).isEmpty)
        #expect(store.database.trouble == .unread, "it was said to be empty")

        let after = store.sittings.record(.setCompleted(true), on: .shipped(2), of: sitting.portion, in: sitting)
        #expect(after == sitting, "an act that was not kept was shown as kept")
        #expect(store.myWird.entries.map(\.programID) == [.shipped(101)], "what was shown went away")
    }

    @Test func aFileThatIsNotAStoreThrowsAndStays() throws {
        let damaged = Data(repeating: 7, count: 4096)
        try damaged.write(to: file)

        #expect(throws: (any Error).self) { try stores(over: file) }
        #expect(try Data(contentsOf: file) == damaged)
    }

    // MARK: - What is read again

    @Test func aChangeIsPublishedByTheStoreThatHoldsItAndNoOther() throws {
        let store = try freshStore().store
        let sitting = Sitting(saying: SittingStoreTests.practices, in: period(of: .shipped(101)))
        let moved = LogBook()
        func watch(_ name: String, _ read: () -> some Any) {
            withObservationTracking { _ = read() } onChange: { moved.debug(name) }
        }
        watch("sittings") { store.sittings.sittings(in: period(of: .shipped(101))) }
        watch("library") { store.library.programs }
        watch("My Wird") { store.myWird.entries }
        watch("notes") { store.notes.sets }
        watch("places") { store.places.bookmarks }
        watch("prayer") { store.prayer.parameters }

        store.sittings.record(.setCompleted(true), on: .shipped(1), of: sitting.portion, in: sitting)

        #expect(moved.debugs == ["sittings"])
    }

    /// Changes the store's file behind its back, as a full or failing phone would.
    private func run(_ statement: String) throws {
        var connection: OpaquePointer?
        defer { sqlite3_close(connection) }
        try #require(sqlite3_open(file.path, &connection) == SQLITE_OK)
        try #require(sqlite3_exec(connection, statement, nil, nil, nil) == SQLITE_OK)
    }

    private func stores(over file: URL) throws -> UserStores {
        try WirdStoreTests.stores(over: ModelContext(
            UserDatabase.modelContainer(ModelConfiguration(url: file, cloudKitDatabase: .none))
        ))
    }
}
