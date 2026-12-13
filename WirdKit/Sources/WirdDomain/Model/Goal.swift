import Foundation

/// How a Practice is counted. One with no Goal is said once, with no counter.
public struct Goal: Sendable, Hashable, Codable {
    /// The number to reach — `nil` where each saying is counted and there is none.
    public let count: Int?
    /// Whether the reader may go past the number.
    public let open: Bool

    public init(count: Int, open: Bool) {
        self.count = count
        self.open = open
    }

    private init() {
        count = nil
        open = true
    }

    /// The numbers a reader can choose.
    public static let counts = 1 ... 1000

    /// Counted, with no number to reach.
    public static let counted = Goal()
}

public extension Goal {
    /// A number typed over a count, held within the numbers a reader can choose. None, or nought, leaves it as it was.
    static func typed(_ typed: Int?, over goal: Goal) -> Goal {
        guard let typed, typed > 0 else { return goal }
        return Goal(count: min(typed, counts.upperBound), open: goal.open || goal.count == nil)
    }
}
