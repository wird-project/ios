import Foundation

/// What a schedule is read for: a Program, or an entry with the reader's own hours.
public protocol Scheduled: Sendable {
    /// The Program it is.
    var programID: ContentID { get }
    /// The entry in My Wird, or `nil` for a Program read on its own.
    var entryID: UUID? { get }
    /// Its place among the others, where times do not decide.
    var position: Int { get }
    /// The days and hours in force, the reader's own hours over the Program's.
    var schedule: Schedule? { get }
    /// The Program's hours, for a day the reader's own do not fit. `nil` where there are no hours of the reader's.
    var programHours: DailyWindow? { get }
}

extension Program: Scheduled {
    public var programID: ContentID { id }
    public var entryID: UUID? { nil }
    public var programHours: DailyWindow? { nil }
}

extension MyWirdEntry: Scheduled {
    public var programID: ContentID { program.id }
    public var entryID: UUID? { entry.id }
    public var position: Int { program.position }
    public var schedule: Schedule? { program.schedule?.at(entry.time) }
    public var programHours: DailyWindow? { entry.time == nil ? nil : program.schedule?.hours }
}
