import Foundation

/// A quarter of a ḥizb: eight to a juzʾ.
public struct MushafQuarter: Identifiable, Sendable, Equatable {
    /// 1…240.
    public let id: Int
    /// Where its first āyah stands.
    public let start: MushafPlace
    /// Its first āyah whole.
    public let arabic: String
    /// That āyah's translation, where the reader has one.
    public let translation: String?

    /// 1…60.
    public var hizb: Int { (id - 1) / 4 + 1 }
    /// How much of its ḥizb comes before it: 0, 0.25, 0.5 or 0.75.
    public var fraction: Double { Double((id - 1) % 4) / 4 }

    public init(id: Int, start: MushafPlace, arabic: String, translation: String?) {
        self.id = id
        self.start = start
        self.arabic = arabic
        self.translation = translation
    }
}
