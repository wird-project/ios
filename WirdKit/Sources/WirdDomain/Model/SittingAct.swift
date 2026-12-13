import Foundation

/// The whole write surface of a sitting.
public enum SittingAct: Sendable, Equatable {
    /// Said this many times more, or fewer where it is negative, toward the Practice's number.
    case advance(Int, toward: Goal?)
    /// Marked as said, or the mark taken back.
    case setCompleted(Bool)
    /// Said from the start again, as if it had not been said in this sitting.
    case restart
    /// Read a reading in shares through this āyah, or back to its beginning, in the window that opened then, or in
    /// none.
    /// Read early, it fills no window, and `opening` is the last one's.
    case read(through: Int, range: SharedRange, opening: Date?, isEarly: Bool = false)
    /// The reader moves their place, so the next share starts after this āyah, or from the first.
    case setPlace(Int?)
}
