import Foundation

/// A Program while it is said: the Practice said now, the wait after its last count, and the end. Lines, Scroll and
/// Page only show it. What was said stands in the sitting, which it is given each time.
public struct ProgramReading: Sendable, Equatable {
    /// After a Practice's last count touches do nothing for a while. They never make it longer, or steady counting
    /// would not be heard again.
    public enum Wait: Sendable, Equatable {
        /// The Practice just finished stays for a moment.
        case atRest
        /// Another one came up, and a quick second touch does not count there.
        case moved

        /// How long it is.
        public var length: Duration {
            switch self {
            case .atRest: .seconds(0.4)
            case .moved: .seconds(0.65)
            }
        }
    }

    /// How the reader came to the Practice said now, until the first touch there.
    public enum Arrival: Sendable {
        case entered, moved, counted
    }

    /// The Practice said now. In Scroll it is the one touched, or the one at the top where the list came to rest.
    public private(set) var current: Int
    /// Whether the end is reached, with its question what next.
    public private(set) var isEnded: Bool
    /// What touches wait for, if anything.
    public private(set) var wait: Wait?
    /// How the reader came to the Practice said now.
    public private(set) var arrival = Arrival.entered
    /// What the last touch is felt as.
    public private(set) var cue = ReadingCue()
    /// How many times a Practice was gone to. Scroll, which stays where the reader has it, goes there at each.
    public private(set) var moves = 0
    private var isHeld = false

    /// A sitting opened at a Practice, or at the first one left. One that is complete opens at its end.
    public init(_ sitting: Sitting, over practices: [Practice], at start: ContentID? = nil) {
        let next = practices.firstIndex { $0.id == start } ?? sitting.resumeIndex(over: practices)
        current = next ?? practices.count - 1
        isEnded = next == nil
    }

    /// The wait that runs now: none while a finger holds the list.
    public var runningWait: Wait? { isHeld ? nil : wait }

    // MARK: - Counting

    /// A touch anywhere: the act it is on the Practice said now. On a complete one it goes on, and is no act.
    public mutating func touch(_ sitting: Sitting, over practices: [Practice]) -> SittingAct? {
        guard wait == nil else { return nil }
        arrival = .counted
        let practice = practices[current]
        if let act = practice.touch(after: sitting[practice.id]) {
            return act
        }
        if !isEnded {
            cue.feel(.swipe)
            go(to: sitting.indexOnward(from: current, over: practices))
        }
        return nil
    }

    /// Scroll's touch, which counts the Practice touched. One that is complete, and not counted past its number, is
    /// left alone.
    public mutating func touch(_ index: Int, _ sitting: Sitting, over practices: [Practice]) -> SittingAct? {
        let practice = practices[index]
        guard practice.touch(after: sitting[practice.id]) != nil else { return nil }
        attend(to: index)
        return touch(sitting, over: practices)
    }

    /// The Practice said now was counted, completed or taken back: `before` is the sitting as it was. One that came to
    /// its end rests, and the next one comes up, or the end where none is left. Where the list stays in its place
    /// there is nothing to wait for.
    public mutating func follow(
        _ sitting: Sitting, from before: Sitting, over practices: [Practice], staying stays: Bool = false
    ) {
        let practice = practices[current]
        let (was, progress) = (before[practice.id], sitting[practice.id])
        guard progress != was else { return }
        isEnded = false
        guard progress.isCompleted || !was.isCompleted else { return }
        arrival = .counted
        let isOnlyCounted = practice.counting == .unending && progress.count > was.count
        guard progress.isCompleted, !was.isCompleted, !isOnlyCounted else { return cue.feel(.count) }
        cue.feel(sitting.isComplete(over: practices) ? .sittingComplete : .practiceComplete)
        if practice.counting.stops, !stays || sitting.nextIndex(after: current, over: practices) == nil {
            wait = .atRest
        }
    }

    /// A Practice was checked from Contents, or its check taken back. Contents stays open, so nothing moves under it.
    public mutating func check(_ practiceID: ContentID, in sitting: Sitting, over practices: [Practice]) {
        let isSaid = sitting.isComplete(over: practices)
        isEnded = isSaid || isEnded && sitting[practiceID].isCompleted
        if sitting[practiceID].isCompleted {
            cue.feel(isSaid ? .sittingComplete : .practiceComplete)
        }
    }

    // MARK: - Moving

    /// The wait is over: after a rest comes the next Practice left below, or the end.
    public mutating func goOnAfterWaiting(_ sitting: Sitting, over practices: [Practice]) {
        if wait == .atRest {
            go(to: sitting.nextIndex(after: current, over: practices))
        } else {
            wait = nil
        }
    }

    /// The list never goes on by itself under a finger: the drag would go on from there and pass one by.
    public mutating func hold(_ holds: Bool) {
        if holds ? wait == .atRest : isHeld {
            isHeld = holds
        }
    }

    /// One on or one back, and past the last one the end. Says whether another Practice is said now.
    @discardableResult
    public mutating func step(_ step: Int, among count: Int) -> Bool {
        let next = current + step
        guard next < count else {
            isEnded = true
            return false
        }
        guard next >= 0 else { return false }
        cue.feel(.swipe)
        move(to: next)
        return true
    }

    /// Goes to a Practice the reader chose.
    public mutating func move(to index: Int) {
        moves += 1
        guard index != current else { return }
        attend(to: index)
        isEnded = false
    }

    /// Something is done to a Practice where it stands: in Scroll it need not be the one at the top.
    public mutating func attend(to index: Int) {
        guard index != current else { return }
        wait = nil
        arrival = .moved
        current = index
    }

    /// Scroll's list was moved by the reader and came to rest with this Practice at the top.
    public mutating func rest(at index: Int) {
        if wait == nil {
            attend(to: index)
        }
    }

    /// Goes on by itself. Touches wait then, so that a quick second one does not count there.
    private mutating func go(to next: Int?) {
        if let next {
            move(to: next)
        } else {
            isEnded = true
        }
        wait = .moved
    }
}

/// What a touch on a reading is felt as. Each one is new, also after another of its kind.
public struct ReadingCue: Sendable, Equatable {
    /// What was done.
    public enum Kind: Sendable {
        case count, practiceComplete, sittingComplete, swipe
    }

    /// What was done last.
    public fileprivate(set) var kind = Kind.count
    private var number = 0

    fileprivate mutating func feel(_ kind: Kind) {
        self.kind = kind
        number += 1
    }
}
