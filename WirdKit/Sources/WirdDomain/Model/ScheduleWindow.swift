import Foundation

/// One occurrence of one Program, bounded by two resolved anchors.
public struct ScheduleWindow: Identifiable, Sendable, Equatable {
    /// The Program that opens.
    public let programID: ContentID
    /// The entry whose hours these are — `nil` where the Program was read on its own.
    public let entryID: UUID?
    /// When it opens.
    public let startAt: Date
    /// When it ends.
    public let endAt: Date
    /// What it opened and ends by, which on some days is not what the reader set.
    public let hours: DailyWindow

    public var id: String { "\(entryID?.uuidString ?? programID.identifierToken)@\(startAt.timeIntervalSince1970)" }

    /// Whether an instant falls inside the half-open window.
    public func contains(_ instant: Date) -> Bool {
        startAt <= instant && instant < endAt
    }

    public init(programID: ContentID, entryID: UUID? = nil, startAt: Date, endAt: Date, hours: DailyWindow) {
        self.programID = programID
        self.entryID = entryID
        self.startAt = startAt
        self.endAt = endAt
        self.hours = hours
    }
}
