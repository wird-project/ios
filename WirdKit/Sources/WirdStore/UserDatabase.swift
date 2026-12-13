import Foundation
import Observation
import SwiftData
import WirdDomain

/// The reader's data on the phone. The stores read it and write to it through here, so there is one save, one place
/// that knows when it failed, and each store reads its lists again after a change to what it holds.
@Observable
public final class UserDatabase {
    /// What went wrong, for the app to say.
    public enum Trouble: Sendable {
        /// Something kept could not be read. What is shown is not all there is, and nothing is decided on it.
        case unread
        /// The last changes are in memory only: the save failed, and `save()` tries it again.
        case unsaved
        /// The last change could not be made, and nothing of it was kept.
        case undone
    }

    private struct Reader {
        let rows: Set<ObjectIdentifier>
        let read: () throws -> Void
    }

    /// The trouble there is now, or `nil`.
    public private(set) var trouble: Trouble?

    @ObservationIgnored let logger: any StoreLogging
    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private var readers: [Reader] = []

    #if DEBUG
        /// Makes every save fail, for a test of what the app says then.
        @ObservationIgnored public var savesNothing = false
    #endif

    /// Opens the reader's data, or an empty store for tests and previews. It throws where the file cannot be read, and
    /// leaves the file as it is.
    public convenience init(inMemory: Bool, logger: any StoreLogging) throws {
        let container = try Self.modelContainer(ModelConfiguration(
            isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none
        ))
        self.init(context: ModelContext(container), logger: logger)
    }

    init(context: ModelContext, logger: any StoreLogging) {
        self.context = context
        self.logger = logger
    }

    /// SwiftData brings a store of any older build to these models by itself, as long as they only gain what is
    /// optional
    /// or has a default. It takes no migration plan, which would have to name the models of every build that a phone
    /// can
    /// come from, and would refuse the store of one it does not name.
    static func modelContainer(_ configuration: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(
            for: AppSettings.self, EntryRow.self, RecitationRow.self, PracticeProgressRow.self,
            CustomWird.self, CustomProgram.self, CustomPractice.self, NoteSetRow.self, NoteRow.self,
            BookmarkRow.self, RecentPlaceRow.self, ChosenPictureRow.self, ProgramPhotoRow.self,
            configurations: configuration
        )
    }

    /// Reads now, and again after each change to one of these rows.
    func follow(_ rows: any PersistentModel.Type..., read: @escaping () throws -> Void) {
        let reader = Reader(rows: Set(rows.map { ObjectIdentifier($0) }), read: read)
        readers.append(reader)
        self.read(or: ()) { try reader.read() }
    }

    /// Reads everything again: what «Try Again» does after something could not be read.
    public func readAgain() {
        trouble = nil
        for reader in readers {
            read(or: ()) { try reader.read() }
        }
    }

    /// What `reading` finds, or `fallback` where the rows cannot be read, which is then the trouble there is.
    func read<Found>(or fallback: Found, _ reading: () throws -> Found) -> Found {
        do {
            return try reading()
        } catch {
            logger.error("What the reader keeps cannot be read", error)
            if trouble != .unread {
                trouble = .unread
            }
            return fallback
        }
    }

    /// Makes a change and saves it, or nothing of it where a row cannot be read or a value cannot be written as text.
    @discardableResult
    func change<Made>(_ change: () throws -> Made) -> Made? {
        do {
            let made = try change()
            save()
            return made
        } catch {
            logger.error("A change cannot be made", error)
            context.rollback()
            readAll(of: nil)
            trouble = trouble == .unread ? .unread : .undone
            return nil
        }
    }

    /// Saves what is not saved yet. Where that fails the changes stay in memory, and a later save takes them too.
    public func save() {
        let changed = context.insertedModelsArray + context.changedModelsArray + context.deletedModelsArray
        do {
            #if DEBUG
                if savesNothing, context.hasChanges {
                    throw CocoaError(.fileWriteOutOfSpace)
                }
            #endif
            try context.save()
            if trouble == .unsaved {
                trouble = nil
            }
        } catch {
            logger.error("The reader's data cannot be saved", error)
            if trouble != .unread {
                trouble = .unsaved
            }
        }
        readAll(of: Set(changed.map { ObjectIdentifier(type(of: $0)) }))
    }

    /// Once the reader was told of a change that was not made. One not saved stays the trouble there is until a save
    /// works, so that it is said once and not at every count of a dhikr after it.
    public func dismissTrouble() {
        if trouble == .undone {
            trouble = nil
        }
    }

    /// Deletes everything the reader keeps. The app has to start again after it.
    public func erase() throws {
        try context.container.erase()
    }

    func fetch<Row: PersistentModel>(_ descriptor: FetchDescriptor<Row>) throws -> [Row] {
        logger.debug("Fetching \(Row.self)")
        return try context.fetch(descriptor)
    }

    func insert(_ row: some PersistentModel) {
        context.insert(row)
    }

    func delete(_ rows: [some PersistentModel]) {
        rows.forEach(context.delete)
    }

    private func readAll(of changed: Set<ObjectIdentifier>?) {
        for reader in readers where changed.map({ !$0.isDisjoint(with: reader.rows) }) ?? true {
            read(or: ()) { try reader.read() }
        }
    }
}
