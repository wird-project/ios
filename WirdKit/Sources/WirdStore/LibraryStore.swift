import Foundation
import Observation
import SwiftData
import WirdDomain

/// The Collections and Programs: the corpus's, read once, and the reader's own.
@Observable
public final class LibraryStore {
    /// The corpus's Collections, in its order.
    public private(set) var shippedCollections: [ShippedCollection] = []
    /// The corpus's Programs, in its order.
    public private(set) var shippedPrograms: [Program] = []
    /// The reader's Collections, in their order.
    public private(set) var ownCollections: [OwnCollection] = []
    /// The reader's Programs, Collection by Collection.
    public private(set) var ownPrograms: [Program] = []
    /// The pictures the reader chose, by Program.
    public internal(set) var chosenPictures: [ContentID: String] = [:]
    /// The photos the reader gave Programs, by Program.
    public internal(set) var photos: [ContentID: ProgramPhoto] = [:]

    private var ownProgramsByCollection: [UUID?: [Program]] = [:]
    /// The Programs deleted that can be had back, by Collection, the last deleted last.
    private var deletedPrograms: [UUID?: [ContentID]] = [:]
    /// The words a Program with no name goes by, given its first Practice.
    @ObservationIgnored private var standIn: ((Practice?) -> (text: String, isArabic: Bool))?

    @ObservationIgnored let database: UserDatabase

    init(_ database: UserDatabase, shipped: @escaping () throws -> ShippedLibrary) {
        self.database = database
        database.follow(CustomWird.self, CustomProgram.self, CustomPractice.self) { [weak self] in
            try self?.readOwn()
        }
        database.follow { [weak self] in try self?.readShipped(shipped) }
        followPictures()
    }

    /// Gives each Program the reader did not name the words it goes by. They are looked up and never kept, so they
    /// follow its first Practice, and a Note that is written again.
    public func nameUnnamed(by words: @escaping (Practice?) -> (text: String, isArabic: Bool)) {
        standIn = words
        database.follow(NoteRow.self) { [weak self] in try self?.readOwn() }
    }

    /// Reads the reader's Programs again: the words some go by came with the Qurʾān.
    public func nameAgain() {
        database.read(or: ()) { try readOwn() }
    }

    /// Every Program: the corpus's, then the reader's.
    public var programs: [Program] {
        shippedPrograms + ownPrograms
    }

    /// The reader's own Programs that read this Note.
    public func ownPrograms(reading noteID: UUID) -> [Program] {
        ownPrograms.filter { $0.practices.contains { $0.selection == .note(noteID: noteID) } }
    }

    /// The Programs of one of the reader's Collections, in their order.
    public func ownPrograms(in collectionID: ContentID) -> [Program] {
        collectionID.ownID.flatMap { ownProgramsByCollection[$0] } ?? []
    }

    /// The Program last deleted from one of the reader's Collections, while it can be had back.
    public func lastDeleted(in collectionID: ContentID) -> ContentID? {
        collectionID.ownID.flatMap { deletedPrograms[$0]?.last }
    }

    /// The shipped Collection that holds a Program, or a copy's original.
    public func collection(of program: Program) -> ShippedCollection? {
        let id = program.collectionID ?? program.sourceID.flatMap { source in
            shippedPrograms.first { $0.id == source }?.collectionID
        }
        return shippedCollections.first { $0.id == id }
    }

    private func readShipped(_ shipped: () throws -> ShippedLibrary) throws {
        guard shippedPrograms.isEmpty else { return }
        let library = try shipped()
        (shippedCollections, shippedPrograms) = (library.collections, library.programs)
    }

    private func readOwn() throws {
        let all = try programRows()
        let rows = Dictionary(grouping: all.filter { $0.deletedAt == nil }, by: \.wirdID)
        let deleted = all.filter { $0.deletedAt != nil }
            .sorted { $0.deletedAt ?? .distantPast < $1.deletedAt ?? .distantPast }
        let practices = try Dictionary(grouping: database.practiceRows(), by: \.programID)
        let byCollection = rows.mapValues { rows in
            rows.compactMap { row in
                let program = row.program(
                    practices: (practices[row.id] ?? []).compactMap { $0.practice(logger: database.logger) },
                    logger: database.logger
                )
                guard let program, program.name == nil else { return program }
                return program.unnamed(goingBy: standIn?(program.practices.first) ?? ("", false))
            }
        }
        let collections = try collectionRows()
        ownProgramsByCollection = byCollection
        deletedPrograms = Dictionary(grouping: deleted, by: \.wirdID).mapValues { $0.map(\.contentID) }
        ownCollections = collections.map(\.collection)
        ownPrograms = collections.flatMap { byCollection[$0.id] ?? [] }
    }

    // MARK: - Collections

    /// Makes a Collection of the reader's own, which must have a name.
    @discardableResult
    public func createCollection(name: String, summary: String?, colour: CollectionColour? = nil) -> ContentID? {
        guard !name.isBlank else { return nil }
        return database.change { try insertCollection(name: name, summary: summary, colour: colour).contentID }
    }

    /// Changes a Collection's name, words and colour. A blank name changes nothing.
    public func renameCollection(_ id: ContentID, name: String, summary: String?, colour: CollectionColour? = nil) {
        guard !name.isBlank else { return }
        database.change {
            guard let collection = try collectionRow(id) else { return }
            collection.name = name
            collection.summary = summary
            if let colour {
                collection.colour = colour.rawValue
            }
            collection.updatedAt = .now
        }
    }

    /// Deletes a Collection with its Programs, and what was said of them.
    public func deleteCollection(_ id: ContentID) {
        database.change {
            guard let collection = try collectionRow(id) else { return }
            for program in try programRows(in: collection.id) {
                try remove(program)
            }
            database.delete([collection])
        }
    }

    // MARK: - Rows

    func insertCollection(name: String, summary: String? = nil, colour: CollectionColour? = nil) throws -> CustomWird {
        let others = try collectionRows()
        let collection = CustomWird(
            name: name,
            summary: summary,
            colour: colour ?? .unused(besides: others.map(\.collection.colour)),
            position: others.map(\.position).next,
            createdAt: .now
        )
        database.insert(collection)
        return collection
    }

    func collectionRow(_ id: ContentID) throws -> CustomWird? {
        try collectionRows().first { $0.id == id.ownID }
    }

    func programRow(_ id: ContentID) throws -> CustomProgram? {
        guard let uuid = id.ownID else { return nil }
        return try database.fetch(FetchDescriptor(predicate: #Predicate<CustomProgram> { $0.id == uuid })).first
    }

    func programRows(in collectionID: UUID) throws -> [CustomProgram] {
        try programRows().filter { $0.wirdID == collectionID }
    }

    func collectionRows() throws -> [CustomWird] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position), SortDescriptor(\.createdAt)]))
    }

    func programRows() throws -> [CustomProgram] {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.position), SortDescriptor(\.createdAt)]))
    }
}

private extension String {
    var isBlank: Bool {
        allSatisfy(\.isWhitespace)
    }
}
