import Foundation

/// The reader's Programs under their prayers, where no place is chosen and no prayer time is known.
public struct UnplacedRound<Item: Scheduled>: Sendable {
    /// What is for one prayer.
    public struct Part: Sendable {
        /// The prayer.
        public let prayer: PrayerAnchor
        /// What is for it, in the reader's order.
        public let items: [Item]
    }

    /// What is for one day to come.
    public struct Day: Sendable {
        /// That day's date.
        public let day: Date
        /// What is for it, in the reader's order.
        public let items: [Item]
    }

    /// Under their prayers, from Fajr.
    public let parts: [Part]
    /// Under the next of their days, nearest first.
    public let later: [Day]
}
