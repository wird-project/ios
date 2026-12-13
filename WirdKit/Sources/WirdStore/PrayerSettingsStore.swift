import Foundation
import Observation
import SwiftData
import WirdDomain

/// The reader's choices for the prayer times.
@Observable
public final class PrayerSettingsStore {
    /// The choices, or the neutral ones while the reader has made none.
    public private(set) var parameters = PrayerParameters.neutral

    @ObservationIgnored private let database: UserDatabase

    init(_ database: UserDatabase) {
        self.database = database
        database.follow(AppSettings.self) { [weak self] in
            guard let self else { return }
            parameters = try row()?.prayerParameters ?? .neutral
        }
    }

    /// Keeps the reader's choices.
    public func set(_ parameters: PrayerParameters) {
        guard parameters != self.parameters else { return }
        database.change {
            let row = try row() ?? AppSettings()
            database.insert(row)
            row.prayerParameters = parameters
        }
    }

    /// The last one changed: a phone can hold two from the time a failed reading made a new one.
    private func row() throws -> AppSettings? {
        try database.fetch(FetchDescriptor(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])).first
    }
}
