import Foundation

/// A set of Practices said together, and when: one occasion of a Collection, or one the reader made.
public struct Program: Identifiable, Sendable, Equatable, Decodable, BilinguallyNamed {
    public let id: ContentID
    /// Its place in its Collection.
    public let position: Int
    /// Its name in the corpus's language, or the reader's own.
    public let name: String?
    /// The corpus's Arabic name.
    public let arabicName: String?
    /// What the reader wrote about a Program of their own. The corpus has none: it describes only its Collections.
    public let summary: String?
    /// The shipped Program this one of the reader's was made from.
    public let sourceID: ContentID?
    /// The shipped Collection that holds it, or `nil` for one of the reader's.
    public let collectionID: Int?
    /// The name of the picture the corpus gives it, or `nil` for one of the reader's.
    public let picture: String?
    /// When the Program runs — `nil` for an untimed one, which the reader opens when its occasion comes.
    public let schedule: Schedule?
    /// What is said in it, in its order.
    public let practices: [Practice]
    /// A Qurʾān Reading holds one Qurʾān Practice, read whole or a share at a time; any other Program holds what the
    /// reader adds, and no share. The corpus ships none.
    public var isReading = false
    /// Whether its name is its own. One of the reader's with none goes by its first Practice's words, until it is
    /// given one.
    public internal(set) var isNamed = true

    enum CodingKeys: String, CodingKey {
        case id, position, name, picture, schedule, practices
        case arabicName = "name_ar"
        case summary = "description"
        case sourceID = "source_id"
        case collectionID = "collection_id"
    }

    public init(
        id: ContentID,
        position: Int,
        name: String?,
        arabicName: String?,
        summary: String? = nil,
        sourceID: ContentID? = nil,
        collectionID: Int? = nil,
        picture: String? = nil,
        schedule: Schedule?,
        practices: [Practice],
        isReading: Bool = false
    ) {
        self.id = id
        self.position = position
        self.name = name
        self.arabicName = arabicName
        self.summary = summary
        self.sourceID = sourceID
        self.collectionID = collectionID
        self.picture = picture
        self.schedule = schedule
        self.practices = practices
        self.isReading = isReading
    }

    /// The same Program under the words it goes by while it has no name.
    public func unnamed(goingBy words: (text: String, isArabic: Bool)) -> Program {
        let text = words.text.isEmpty ? nil : words.text
        var program = Program(
            id: id, position: position, name: words.isArabic ? nil : text,
            arabicName: words.isArabic ? text : nil, summary: summary, sourceID: sourceID,
            collectionID: collectionID, picture: picture, schedule: schedule, practices: practices,
            isReading: isReading
        )
        program.isNamed = false
        return program
    }

    /// Whether the Program carries no schedule, so no window ever opens it.
    public var isUntimed: Bool {
        schedule == nil
    }

    /// The Practice read a share at a time, in a reading in shares.
    public var sharedPractice: Practice? {
        practices.first { $0.share != nil }
    }

    /// Whether the schedule and the Practices can stand together. A Reading holds one Qurʾān Practice; only its share,
    /// on a range and beside no count, is never started over, and never each day either; read whole, it may be both.
    public var isSound: Bool {
        if let schedule, !schedule.opensWindow {
            return false
        }
        guard isReading else {
            return practices.allSatisfy { $0.share == nil } && (schedule?.resets != .never || practices.isEmpty)
        }
        guard let one = practices.first else { return true }
        guard practices.count == 1, one.selection.corpus == .quran else { return false }
        guard let share = one.share else { return schedule?.resets != .never }
        guard share.isPaced else { return one.goal == nil }
        return one.goal == nil && one.selection.isQuranRange && share.amount > 0 && schedule?.resets != .daily
    }
}
