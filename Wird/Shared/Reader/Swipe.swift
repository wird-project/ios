import Observation
import SwiftUI

/// What a finished drag does: 1 goes on, -1 goes back, 0 stays.
///
/// Distances are in points down the list, where 0 is the Practice at its start and `travel` is at its end. Speeds are
/// in points per millisecond. A drag begins after its first 10 points, so the finger has gone that much farther than
/// these say.
nonisolated enum Swipe {
    /// What a slow drag needs, or half the way where that is shorter.
    static let far: CGFloat = 50
    static let short: CGFloat = 15
    static let fast: CGFloat = 0.4
    /// How long a drag let go of would go on at its own speed, in milliseconds.
    static let carry: CGFloat = 500
    /// How near to its end a tall Practice is already at its end.
    static let nearly: CGFloat = 44

    static func needed(for reach: CGFloat) -> CGFloat {
        min(reach / 2, far)
    }

    static func step(from start: CGFloat, to end: CGFloat, velocity: CGFloat, travel: CGFloat, reach: Reach) -> Int {
        func moves(_ drag: CGFloat, _ speed: CGFloat, _ reach: CGFloat) -> Bool {
            reach > 0 && drag >= 0 && (drag >= short || speed >= fast) && drag + speed * carry >= needed(for: reach)
        }
        if start >= travel - nearly, moves(end - start, velocity, reach.next) {
            return 1
        }
        if start <= nearly, moves(start - end, -velocity, reach.back) {
            return -1
        }
        return 0
    }

    /// How near a drag is to moving: 1 goes on if let go of, -1 goes back.
    static func pull(at offset: CGFloat, travel: CGFloat, reach: Reach) -> CGFloat {
        share(of: offset, travel: travel, over: Reach(back: needed(for: reach.back), next: needed(for: reach.next)))
    }

    /// How much of its way a drag has gone: 1 has brought the one after where it is said, -1 the one before.
    static func share(of offset: CGFloat, travel: CGFloat, over reach: Reach) -> CGFloat {
        if offset > travel, reach.next > 0 {
            return min(1, (offset - travel) / reach.next)
        }
        if offset < 0, reach.back > 0 {
            return max(-1, offset / reach.back)
        }
        return 0
    }
}

/// The drag under way, for the Practices that change with it.
@Observable final class Drag {
    /// Lights one up and dims the other: whole as soon as letting go would move.
    var pull: CGFloat = 0
    /// Opens the one it goes to: whole once that one is where it is said.
    var share: CGFloat = 0
}
