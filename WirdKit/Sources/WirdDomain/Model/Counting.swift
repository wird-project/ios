import Foundation

/// What a touch does to a Practice.
public enum Counting: Sendable, Equatable {
    /// Said once, and marked.
    case once
    /// Counted to its number, where it stops.
    case upTo(Int)
    /// Counted to its number and past it.
    case past(Int)
    /// Counted with no number to reach.
    case unending

    /// How a Practice with this Goal is counted.
    public init(_ goal: Goal?) {
        guard let goal else {
            self = .once
            return
        }
        switch goal.count {
        case nil: self = .unending
        case let number? where goal.open: self = .past(number)
        case let number? where number > 1: self = .upTo(number)
        default: self = .once
        }
    }

    /// The number to reach, or `nil` where there is none or it is said once.
    public var number: Int? {
        switch self {
        case let .upTo(number), let .past(number): number
        case .once, .unending: nil
        }
    }

    /// Whether finishing it is the end of it, so the sitting goes on by itself.
    public var stops: Bool {
        switch self {
        case .once, .upTo: true
        case .past, .unending: false
        }
    }
}

public extension Practice {
    /// What a touch does to it.
    var counting: Counting { Counting(goal) }

    /// The act one touch is, or `nil` where a touch does nothing any more.
    func touch(after progress: PracticeProgress) -> SittingAct? {
        guard !(progress.isCompleted && counting.stops) else { return nil }
        return counting == .once ? .setCompleted(true) : .advance(1, toward: goal)
    }

    /// The act that finishes it without a touch for each time: a count goes to its number, anything else is marked.
    func finishing(after progress: PracticeProgress) -> SittingAct? {
        guard !progress.isCompleted else { return nil }
        return counting.number.map { .advance($0 - progress.count, toward: goal) } ?? .setCompleted(true)
    }

    /// Whether beginning it again loses a count, so the reader is asked first.
    func losesCount(of progress: PracticeProgress) -> Bool {
        counting.number != nil || progress.count > 0
    }

    /// The same Practice with another number.
    func counted(to goal: Goal) -> Practice {
        Practice(id: id, selection: selection, goal: goal, share: share, proof: proof)
    }

    /// How much of it is said, from 0 to 1.
    func fraction(of progress: PracticeProgress) -> Double {
        if progress.isCompleted {
            return 1
        }
        return counting.number.map { Double(progress.count) / Double($0) } ?? 0
    }
}

public extension Sitting {
    /// The Practice the sitting goes on with by itself: the first one below that is not complete.
    func nextIndex(after index: Int, over practices: [Practice]) -> Int? {
        practices.indices.dropFirst(index + 1).first { !self[practices[$0].id].isCompleted }
    }

    /// Where a touch on a complete Practice goes: the next one left, or the one after it where none is. `nil` is the
    /// end.
    func indexOnward(from index: Int, over practices: [Practice]) -> Int? {
        nextIndex(after: index, over: practices) ?? practices.indices.dropFirst(index + 1).first
    }

    /// The Practices as this sitting counts them: their numbers are the ones it was begun with.
    func counting(_ practices: [Practice]) -> [Practice] {
        practices.map { practice in
            portion.first { $0.id == practice.id }?.goal.map(practice.counted) ?? practice
        }
    }

    /// How much of the sitting is said, each Practice weighing the same, wherever the reader is in it.
    func fraction(over practices: [Practice]) -> Double {
        guard !practices.isEmpty else { return 0 }
        return practices.reduce(0) { $0 + $1.fraction(of: self[$1.id]) } / Double(practices.count)
    }
}
