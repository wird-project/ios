import Foundation

/// A span's āyāt, in muṣḥaf order, plus the one operation that puts app text between them.
public struct QuranSpanText: Sendable, Equatable {
    /// The separator printed between two āyāt on screen.
    public static let displaySeparator = " "

    /// The separator placed between two āyāt when a span is copied.
    public static let copySeparator = "\n\n"

    /// The āyāt, in muṣḥaf order.
    public let ayat: [AyahText]

    public init(ayat: [AyahText]) {
        self.ayat = ayat
    }

    /// Whether the corpus had no āyah for it.
    public var isEmpty: Bool { ayat.isEmpty }

    /// The whole span as the screen draws it.
    public var displayText: String {
        ayat.map(\.displayText).joined(separator: Self.displaySeparator)
    }

    /// The whole span as it is copied and shared.
    public var canonicalText: String {
        ayat.map(\.canonicalText).joined(separator: Self.copySeparator)
    }
}
