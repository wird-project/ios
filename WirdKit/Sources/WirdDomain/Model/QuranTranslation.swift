import Foundation

/// A span's curated translation, in muṣḥaf order, and the resource it came from.
public struct QuranTranslation: Sendable, Equatable {
    /// The separator placed between two translated āyāt.
    public static let separator = "\n\n"

    /// The name of the resource the translation came from.
    public let attribution: String

    /// One line per āyah, in muṣḥaf order.
    public let lines: [String]

    public init(attribution: String, lines: [String]) {
        self.attribution = attribution
        self.lines = lines
    }

    /// Whether no āyah of it is translated.
    public var isEmpty: Bool { lines.isEmpty }

    /// The whole translation as it is copied and shared.
    public var text: String { lines.joined(separator: Self.separator) }
}
