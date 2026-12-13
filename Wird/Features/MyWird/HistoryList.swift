import Foundation
import WirdDomain
import WirdStore

/// What History has read of what was said, a page at a time, the newest first.
struct HistoryList {
    private static let pageSize = 50

    private var kept: [Sitting] = []
    /// Where what is older goes on, or `nil` once all is read.
    private(set) var next: SittingPage.Cursor?
    private(set) var isRead = false

    /// Reads again from the newest, as far as before: what was gone on with has changed.
    mutating func read(_ sittings: SittingStore) {
        let page = sittings.kept(limit: max(kept.count, Self.pageSize))
        (kept, next, isRead) = (page.sittings, page.next, true)
    }

    mutating func readMore(_ sittings: SittingStore) {
        guard let next else { return }
        let page = sittings.kept(limit: Self.pageSize, after: next)
        kept += page.sittings
        self.next = page.next
    }

    /// What was said of Programs that are still there.
    func days(of programs: [ContentID: Program], dayOf: (Date) -> Date) -> [HistoryDay] {
        HistoryDay.days(of: kept.filter { programs[$0.programID] != nil }, since: next?.openedAt, dayOf: dayOf)
    }
}
