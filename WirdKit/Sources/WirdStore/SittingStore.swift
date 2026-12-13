import Foundation
import Observation
import SwiftData
import WirdDomain

/// What the reader said and read, sitting by sitting.
@Observable
public final class SittingStore {
    @ObservationIgnored let database: UserDatabase
    @ObservationIgnored private let library: LibraryStore

    /// Moves with every change to a sitting, so a view that read one reads it again.
    public private(set) var revision = 0
    /// Moves when a Practice is finished or taken back, a share is read or a sitting removed, and not with every count.
    public private(set) var completionRevision = 0

    init(_ database: UserDatabase, library: LibraryStore) {
        self.database = database
        self.library = library
        fillLastOpened()
        database.follow(RecitationRow.self, PracticeProgressRow.self) { [weak self] in
            self?.revision += 1
        }
    }

    /// The period's sittings, the last begun first: a Program may be read again.
    public func sittings(in period: ResetPeriod) -> [Sitting] {
        _ = revision
        return database.read(or: []) {
            let others = try otherEntries(than: period.entryID, of: period.programID)
            return try recentRows(of: period, besides: others)
                .compactMap(sitting(from:))
                .filter { $0.belongs(to: period) }
        }
    }

    /// A sitting as it stands now, or `nil` where nothing of it was kept, or it was removed.
    public func sitting(_ id: UUID) -> Sitting? {
        _ = revision
        return database.read(or: nil) { try sittingRow(id).flatMap(sitting(from:)) }
    }

    /// The reading in shares the last period left unfinished, where this period has none of its own yet.
    public func unfinishedReading(before period: ResetPeriod) -> Sitting? {
        guard !period.isOpenEnded else { return nil }
        _ = revision
        return database.read(or: nil) {
            let code = period.programID.identifierToken
            let others = try otherEntries(than: period.entryID, of: period.programID)
            var descriptor = FetchDescriptor<RecitationRow>(
                predicate: #Predicate { $0.programCode == code }, sortBy: [SortDescriptor(\.begunAt, order: .reverse)]
            )
            descriptor.fetchLimit = others.isEmpty ? 1 : nil
            let row = try database.fetch(descriptor).first { !$0.isOf(others) }
            return try row.flatMap(sitting(from:)).flatMap { last in
                let isEarlier = last.periodStart < period.startAt && !last.belongs(to: period)
                return isEarlier && last.endedAt == nil && last.progress.values.contains { $0.place != nil }
                    ? last
                    : nil
            }
        }
    }

    /// Keeps one act. A sitting is stored from its first act on, so a Program only opened leaves nothing. Where the act
    /// cannot be kept the sitting comes back as it was.
    @discardableResult
    public func record(
        _ act: SittingAct,
        on practiceID: ContentID,
        of practices: [Practice],
        in sitting: Sitting,
        at instant: Date = .now
    ) -> Sitting {
        let kept = database.change {
            let row = try sittingRow(sitting.id)
            var current = try row.flatMap(self.sitting(from:)) ?? sitting
            current.apply(act, to: practiceID, over: practices, at: instant)
            try keep(current, practiceID, in: row ?? insert(sitting))
            return current
        } ?? sitting
        let (before, after) = (sitting[practiceID], kept[practiceID])
        if before.isCompleted != after.isCompleted || before.openings != after.openings {
            completionRevision += 1
        }
        return kept
    }

    /// Gives a Practice of the reader's own another number, in its Program and in this sitting. One already complete
    /// takes it from the next sitting on.
    public func setCount(
        _ goal: Goal, of practice: Practice, among practices: [Practice], in sitting: Sitting
    ) -> Sitting {
        defer { completionRevision += 1 }
        return database.change {
            try library.setGoal(goal, of: practice.id)
            let row = try sittingRow(sitting.id)
            var current = try row.flatMap(self.sitting(from:)) ?? sitting
            guard !current[practice.id].isCompleted else { return current }
            current.setGoal(goal, of: practice.id, over: practices)
            if let row {
                // Practices that cannot be read come back as none, and are never written over.
                if !current.portion.isEmpty {
                    row.portionJSON = try current.portion.storedJSON
                }
                try keep(current, practice.id, in: row)
            }
            return current
        } ?? sitting
    }

    /// Takes a sitting out of the record.
    public func remove(_ id: UUID) {
        database.change {
            guard let row = try sittingRow(id) else { return }
            try database.remove(row)
        }
        completionRevision += 1
    }

    /// Takes one opening of a reading in shares out of the record. The place stays where it is.
    public func removeOpening(at openedAt: Date, from sittingID: UUID) {
        database.change {
            for row in try database.progressRows(of: sittingID) {
                var progress = row.progress(logger: database.logger)
                progress.openings.removeAll { $0.openedAt == openedAt }
                try row.apply(progress)
            }
            if let row = try sittingRow(sittingID), let sitting = try sitting(from: row) {
                row.lastOpenedAt = sitting.lastOpenedAt
            }
        }
        completionRevision += 1
    }

    // MARK: - Rows

    /// Gives the sittings of builds up to 8 what those did not keep.
    private func fillLastOpened() {
        let never = Date.distantPast
        let rows = database.read(or: []) {
            try database.fetch(FetchDescriptor<RecitationRow>(predicate: #Predicate { $0.lastOpenedAt == never }))
        }
        guard !rows.isEmpty else { return }
        database.change {
            for row in rows {
                row.lastOpenedAt = try sitting(from: row)?.lastOpenedAt ?? row.openedAt
            }
        }
    }

    private func keep(_ current: Sitting, _ practiceID: ContentID, in row: RecitationRow) throws {
        row.endedAt = current.endedAt
        row.lastOpenedAt = current.lastOpenedAt
        let code = practiceID.identifierToken
        if let kept = try database.progressRows(of: row.id).first(where: { $0.practiceIDCode == code }) {
            try kept.apply(current[practiceID])
        } else {
            try database.insert(PracticeProgressRow(
                recitationID: row.id,
                practiceID: practiceID,
                progress: current[practiceID]
            ))
        }
    }

    private func insert(_ sitting: Sitting) throws -> RecitationRow {
        if sitting.isOpenEnded {
            try setAsideOpenRows(before: sitting)
        }
        let row = try RecitationRow(sitting)
        database.insert(row)
        for (practiceID, progress) in sitting.progress {
            try database.insert(PracticeProgressRow(
                recitationID: row.id,
                practiceID: practiceID,
                progress: progress
            ))
        }
        return row
    }

    private func setAsideOpenRows(before sitting: Sitting) throws {
        let code = sitting.programID.identifierToken
        let openEnd = ResetPeriod.openEnd
        let others = try otherEntries(than: sitting.entryID, of: sitting.programID)
        let open = try database.fetch(FetchDescriptor<RecitationRow>(
            predicate: #Predicate { $0.programCode == code && $0.periodEnd == openEnd && $0.endedAt == nil }
        ))
        for row in open where !row.isOf(others) {
            row.endedAt = .now
        }
    }

    /// The other entries of the Program in My Wird, whose sittings are their own. What was said outside My Wird, or
    /// from an entry removed since, is the Program's.
    private func otherEntries(than entryID: UUID?, of programID: ContentID) throws -> Set<UUID> {
        try Set(database.entryRows(of: programID).map(\.id)).subtracting([entryID].compactMap(\.self))
    }

    private func recentRows(of period: ResetPeriod, besides others: Set<UUID>) throws -> [RecitationRow] {
        let code = period.programID.identifierToken
        let newestFirst = [SortDescriptor(\RecitationRow.begunAt, order: .reverse)]
        guard period.isOpenEnded else {
            let dayBefore = period.startAt.addingTimeInterval(-86400)
            let dayAfter = period.startAt.addingTimeInterval(86400)
            return try database.fetch(FetchDescriptor(
                predicate: #Predicate<RecitationRow> {
                    $0.programCode == code && $0.periodStart > dayBefore && $0.periodStart < dayAfter
                },
                sortBy: newestFirst
            )).filter { !$0.isOf(others) }
        }
        let openEnd = ResetPeriod.openEnd
        var descriptor = FetchDescriptor(
            predicate: #Predicate<RecitationRow> { $0.programCode == code && $0.periodEnd == openEnd },
            sortBy: newestFirst
        )
        descriptor.fetchLimit = others.isEmpty ? 1 : nil
        return try Array(database.fetch(descriptor).filter { !$0.isOf(others) }.prefix(1))
    }

    private func sittingRow(_ id: UUID) throws -> RecitationRow? {
        try database.fetch(FetchDescriptor(predicate: #Predicate<RecitationRow> { $0.id == id })).first
    }

    private func sitting(from row: RecitationRow) throws -> Sitting? {
        try row.sitting(progress: database.progressRows(of: row.id), logger: database.logger)
    }
}

private extension RecitationRow {
    func isOf(_ entries: Set<UUID>) -> Bool {
        entryID.map(entries.contains) ?? false
    }
}
