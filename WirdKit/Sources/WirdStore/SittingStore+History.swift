import Foundation
import SwiftData
import WirdDomain

/// A page of what was kept, the last opened first.
public struct SittingPage {
    /// Where the next page goes on.
    public struct Cursor: Equatable {
        /// The oldest opening of the page. Every sitting opened after it was given.
        public let openedAt: Date
        /// The sittings of that very instant which were given.
        let given: Set<UUID>
    }

    /// The sittings, without those this build cannot read.
    public let sittings: [Sitting]
    /// `nil` where the page holds the oldest.
    public let next: Cursor?
}

public extension SittingStore {
    /// Every sitting kept, a page at a time, the last opened first.
    func kept(limit: Int, after cursor: SittingPage.Cursor? = nil) -> SittingPage {
        _ = revision
        return database.read(or: SittingPage(sittings: [], next: nil)) {
            var descriptor = FetchDescriptor<RecitationRow>(sortBy: [SortDescriptor(\.lastOpenedAt, order: .reverse)])
            if let boundary = cursor?.openedAt {
                descriptor.predicate = #Predicate { $0.lastOpenedAt <= boundary }
            }
            let given = cursor?.given ?? []
            descriptor.fetchLimit = given.count + limit + 1

            let left = try database.fetch(descriptor).filter { !given.contains($0.id) }
            let rows = left.prefix(limit)
            let recorded = try Dictionary(grouping: progressRows(ofAny: rows.map(\.id)), by: \.recitationID)
            return SittingPage(
                sittings: rows.compactMap { $0.sitting(progress: recorded[$0.id] ?? [], logger: database.logger) },
                next: left.count > limit ? Self.cursor(after: rows, from: cursor) : nil
            )
        }
    }

    private static func cursor(after rows: ArraySlice<RecitationRow>, from last: SittingPage.Cursor?)
        -> SittingPage.Cursor?
    {
        guard let oldest = rows.last?.lastOpenedAt else { return nil }
        let given = Set(rows.filter { $0.lastOpenedAt == oldest }.map(\.id))
        return SittingPage.Cursor(
            openedAt: oldest, given: last?.openedAt == oldest ? given.union(last?.given ?? []) : given
        )
    }

    private func progressRows(ofAny sittingIDs: [UUID]) throws -> [PracticeProgressRow] {
        guard !sittingIDs.isEmpty else { return [] }
        return try database.fetch(FetchDescriptor(
            predicate: #Predicate<PracticeProgressRow> { sittingIDs.contains($0.recitationID) }
        ))
    }
}
