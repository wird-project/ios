import Foundation

/// How long one sitting may be gone on with, and the window it was reached through.
public struct ResetPeriod: Sendable, Equatable {
    /// The Program it is a period of.
    public let programID: ContentID
    /// The entry in My Wird, or `nil` where there is none.
    public let entryID: UUID?
    /// `nil` for a Program with no set time.
    public let window: ScheduleWindow?
    /// When the period begins.
    public let startAt: Date
    /// When it ends and the Program starts over.
    public let endAt: Date

    public init(window: ScheduleWindow, startAt: Date, endAt: Date) {
        programID = window.programID
        entryID = window.entryID
        self.window = window
        self.startAt = startAt
        self.endAt = endAt
    }

    private init(openEnded programID: ContentID, entryID: UUID?, window: ScheduleWindow?) {
        self.programID = programID
        self.entryID = entryID
        self.window = window
        startAt = .distantPast
        endAt = Self.openEnd
    }

    /// A Program with no set time: its sitting stays open until it is finished.
    public static func untimed(_ programID: ContentID, entryID: UUID? = nil) -> ResetPeriod {
        ResetPeriod(openEnded: programID, entryID: entryID, window: nil)
    }

    /// A Program that opens at its times and never starts over.
    public static func unending(_ window: ScheduleWindow) -> ResetPeriod {
        ResetPeriod(openEnded: window.programID, entryID: window.entryID, window: window)
    }

    /// Whether only finishing it ends a sitting in it.
    public var isOpenEnded: Bool {
        endAt == Self.openEnd
    }

    /// The end of a period that only finishing ends.
    public static let openEnd = Date.distantFuture
}
