import Foundation

/// The reader's reminder on one entry, which is the only home a reminder has.
public struct Reminder: Sendable, Equatable, Codable {
    /// The minutes from the start that the reader can choose.
    public static let firstRange = -60 ... 60
    /// The minutes from the end that the reader can choose.
    public static let secondRange = -60 ... -5
    /// How many minutes one step of the choice is. What VoiceOver says of it, «5 minutes», stands in the catalog.
    public static let step = 5

    /// Signed minutes from the start; `nil` is off.
    public var first: Int?
    /// Signed minutes from the end, never after it; `nil` is off.
    public var second: Int?
    /// Whether it comes without a sound.
    public var isQuiet: Bool
    /// Whether a sitting already said takes back what is still pending.
    public var skipsIfRead: Bool
    /// What the banner says in the Program's place.
    public var words: String?

    public init(
        first: Int? = nil,
        second: Int? = nil,
        isQuiet: Bool = false,
        skipsIfRead: Bool = true,
        words: String? = nil
    ) {
        self.first = first.map { min(max($0, Self.firstRange.lowerBound), Self.firstRange.upperBound) }
        self.second = second.map { min(max($0, Self.secondRange.lowerBound), Self.secondRange.upperBound) }
        self.isQuiet = isQuiet
        self.skipsIfRead = skipsIfRead
        self.words = words
    }
}
