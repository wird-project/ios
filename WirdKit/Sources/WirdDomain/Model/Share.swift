import Foundation

/// How much of a long Qurʾān range is read each time its Program opens. A reading «All of It» is one share of the
/// whole.
public struct Share: Sendable, Hashable, Codable {
    /// What a share is counted in.
    public enum Unit: String, Sendable, Equatable, Codable {
        case juz, hizb, pages, ayat, whole
    }

    /// «All of It».
    public static let whole = Share(amount: 1, unit: .whole)

    /// Whether the reading goes on from one time to the next, a share at a time, rather than read whole each time.
    public var isPaced: Bool {
        unit != .whole
    }

    /// How many units are read each time.
    public let amount: Int
    /// What they are counted in.
    public let unit: Unit

    public init(amount: Int, unit: Unit) {
        self.amount = amount
        self.unit = unit
    }
}
