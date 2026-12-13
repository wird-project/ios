import Foundation

/// One entry in My Wird: the Program it points at, with the reader's own hours and reminder.
public struct Entry: Identifiable, Sendable, Equatable {
    public let id: UUID
    /// The Program it points at, shipped or the reader's.
    public let programID: ContentID
    /// The order of the Programs with no set time; the others stand by their time.
    public let position: Int
    /// The reader's own hours inside the Program's days — `nil` where they keep the Program's.
    public var time: DailyWindow?
    /// The reminder, or `nil` where none is set.
    public var reminder: Reminder?
    /// Whether the share of a reading was opened and nothing of it is read yet.
    public let isShareOpened: Bool

    public init(
        id: UUID = UUID(),
        programID: ContentID,
        position: Int,
        time: DailyWindow? = nil,
        reminder: Reminder? = nil,
        isShareOpened: Bool = false
    ) {
        self.id = id
        self.programID = programID
        self.position = position
        self.time = time
        self.reminder = reminder
        self.isShareOpened = isShareOpened
    }
}
