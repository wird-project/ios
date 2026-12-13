import Foundation

/// A Program of the reader's own while it is made, copied or changed. Nothing of it is kept until it is saved, and then
/// all of it at once.
public struct ProgramDraft: Identifiable, Sendable, Equatable {
    /// What it began from.
    public enum Origin: Sendable, Equatable {
        /// Nothing: a Program being made.
        case new
        /// Another Program. One of the corpus's gives its copy its place in My Wird, with its hours and reminder.
        case copy(original: ContentID)
        /// The Program itself, which is changed.
        case kept
    }

    public let id: ContentID
    /// What it began from.
    public let origin: Origin
    /// The shipped Program it was once copied from.
    public let sourceID: ContentID?
    /// Whether it is a Qurʾān Reading, which keeps its one text as it was made.
    public let isReading: Bool
    /// What the reader typed. With none, it goes by its first Practice's words.
    public var name = ""
    /// The reader's own line about it.
    public var summary = ""
    /// When it comes, or `nil` for one with no set time.
    public var schedule: Schedule?
    /// What is said in it, in its order.
    public var practices: [Practice] = []
    /// Where it is kept, or `nil` while the reader has no Collection: the first is then made as it is saved.
    public var collectionID: ContentID?
    /// Whether it stands in My Wird.
    public var isInMyWird = true
    /// The picture the reader chose, or `nil` for the one made for it.
    public var picture: String?
    /// The reader's own photo.
    public var photo: ProgramPhoto?

    /// A Program being made, in My Wird and at set times to begin with.
    public init(in collectionID: ContentID?, holding practices: [Practice] = [], isReading: Bool = false) {
        id = .own(UUID())
        origin = .new
        sourceID = nil
        self.isReading = isReading
        self.practices = practices
        self.collectionID = collectionID
        schedule = setTimes
    }

    /// A copy of a Program, with Practices of its own.
    public init(copying program: Program, named name: String, in collectionID: ContentID?, isInMyWird: Bool) {
        id = .own(UUID())
        origin = .copy(original: program.id)
        sourceID = program.id.shippedID == nil ? nil : program.id
        isReading = program.isReading
        self.name = name
        summary = program.summary ?? ""
        schedule = program.schedule
        practices = program.practices.map(\.copied)
        self.collectionID = collectionID
        self.isInMyWird = isInMyWird
    }

    /// A Program kept already, as it stands.
    public init(changing program: Program, in collectionID: ContentID?, isInMyWird: Bool) {
        id = program.id
        origin = .kept
        sourceID = program.sourceID
        isReading = program.isReading
        name = program.isNamed ? program.name ?? "" : ""
        summary = program.summary ?? ""
        schedule = program.schedule
        practices = program.practices
        self.collectionID = collectionID
        self.isInMyWird = isInMyWird
    }

    // MARK: - What it is

    /// The name that is kept, with none where nothing was typed.
    public var keptName: String? { Self.typed(name) }

    /// The reader's line that is kept.
    public var keptSummary: String? { Self.typed(summary) }

    private static func typed(_ text: String) -> String? {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return typed.isEmpty ? nil : typed
    }

    /// The Program as it would be kept.
    public var program: Program {
        Program(
            id: id, position: 0, name: keptName, arabicName: nil, summary: keptSummary, sourceID: sourceID,
            schedule: schedule, practices: practices, isReading: isReading
        )
    }

    /// The Program whose place in My Wird it has, or takes.
    public var programInMyWird: ContentID {
        if case let .copy(original) = origin, original.shippedID != nil {
            return original
        }
        return id
    }

    /// Whether there is something to save: a change to one that is kept, and in any other a first Practice.
    public func canBeSaved(since opened: ProgramDraft) -> Bool {
        origin == .kept ? self != opened : !practices.isEmpty
    }

    // MARK: - Changing it

    /// Every day from Fajr until Isha. A reading in shares goes on from one time to the next and never starts over.
    private var setTimes: Schedule {
        practices.contains { $0.share?.isPaced == true } ? .fajrToIsha.resetting(.never) : .fajrToIsha
    }

    /// Whether it comes at set times. Turned on, it has those a new Program comes with.
    public var isTimed: Bool {
        get { schedule != nil }
        set { schedule = newValue ? setTimes : nil }
    }

    /// Puts a changed Practice in the place of the one it was.
    public mutating func change(_ practice: Practice) {
        if let place = practices.firstIndex(where: { $0.id == practice.id }) {
            practices[place] = practice
        }
    }

    /// Takes a Practice out, and says which one now stands nearest to where it was: the next, or the one before it.
    @discardableResult
    public mutating func remove(_ id: ContentID) -> ContentID? {
        guard let place = practices.firstIndex(where: { $0.id == id }) else { return nil }
        practices.remove(at: place)
        return practices.indices.contains(place) ? practices[place].id : practices.last?.id
    }
}

extension ProgramDraft: Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
