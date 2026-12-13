import Foundation
import os
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// A log a test can read.
final class LogBook: StoreLogging {
    private let lines = OSAllocatedUnfairLock(initialState: (debugs: [String](), errors: [String]()))

    var debugs: [String] { lines.withLock(\.debugs) }
    var errors: [String] { lines.withLock(\.errors) }

    nonisolated func debug(_ message: String) {
        lines.withLock { $0.debugs.append(message) }
    }

    nonisolated func error(_ message: String, _ cause: (any Error)?) {
        lines.withLock { $0.errors.append("\(message) \(cause.map { "\($0)" } ?? "")") }
    }
}

func freshStore(logger: LogBook = LogBook()) throws -> (store: UserStores, context: ModelContext) {
    let context = try ModelContext(UserDatabase.modelContainer(ModelConfiguration(
        isStoredInMemoryOnly: true,
        cloudKitDatabase: .none
    )))
    return (stores(over: context, logger: logger), context)
}

/// The stores as the next launch makes them, over a corpus with no Programs.
func stores(over context: ModelContext, logger: LogBook = LogBook()) -> UserStores {
    UserStores(database: UserDatabase(context: context, logger: logger)) {
        ShippedLibrary(collections: [], programs: [])
    }
}

extension MyWirdStore {
    func setTime(_ time: DailyWindow?, for id: UUID) {
        change(id) { $0.time = time }
    }

    func setReminder(_ reminder: Reminder?, for id: UUID) {
        change(id) { $0.reminder = reminder }
    }

    private func change(_ id: UUID, _ change: (inout Entry) -> Void) {
        guard var entry = entries.first(where: { $0.id == id }) else { return }
        change(&entry)
        keepTimeAndReminder(of: [MyWirdEntry(entry: entry, program: Program(
            id: entry.programID, position: 0, name: nil, arabicName: nil, schedule: dailyFixture, practices: []
        ))])
    }
}

func count<T: PersistentModel>(of _: T.Type, in context: ModelContext) throws -> Int {
    try context.fetch(FetchDescriptor<T>()).count
}

let dailyFixture = Schedule(
    resets: .daily,
    daily: DailyWindow(
        from: AnchoredTime(anchor: .maghrib, offsetMinutes: 0),
        until: AnchoredTime(anchor: .isha, offsetMinutes: 0)
    )
)

let weeklyFixture = Schedule(
    resets: .weekly,
    daily: nil,
    weekly: WeeklyDays(days: [.fri])
)

let morningHours = DailyWindow(
    from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .dhuhr, offsetMinutes: 0)
)

func period(of programID: ContentID, entry: UUID? = nil, startingAfter seconds: TimeInterval = 0) -> ResetPeriod {
    let start = Date(timeIntervalSince1970: 1_787_100_000 + seconds)
    let window = ScheduleWindow(
        programID: programID, entryID: entry, startAt: start, endAt: start.addingTimeInterval(7 * 3600),
        hours: morningHours
    )
    return ResetPeriod(window: window, startAt: window.startAt, endAt: window.endAt)
}

extension UserStores {
    /// What Edit Program does: changes a Program's draft and saves it.
    @discardableResult
    func edit(_ id: ContentID, _ change: (inout ProgramDraft) -> Void) throws -> ContentID? {
        var draft = try #require(library.draft(of: id))
        change(&draft)
        return library.save(draft, firstCollectionNamed: "My Programs")
    }
}
