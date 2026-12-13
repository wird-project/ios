import Foundation
import SwiftData
import Testing
import WirdDomain
@testable import WirdStore

/// JSON holds no infinite number, so an opening at no real date stands for any value that cannot be written.
@MainActor
struct UnwritableValueTests {
    private static let never = Date(timeIntervalSince1970: .infinity)
    private static let range = SharedRange(amount: 2, ayat: (1 ... 6).map { SharedRange.Ayah(id: $0, unit: $0) })
    private static let reading = Practice(
        id: .shipped(1), selection: .quranJuz(juzID: 1), goal: nil, share: Share(amount: 2, unit: .ayat), proof: []
    )

    @Test func aChangeThatCannotBeWrittenLeavesWhatWasKept() throws {
        let logs = LogBook()
        let (store, context) = try freshStore(logger: logs)
        let sitting = Self.read(through: 2, at: .now, in: Sitting(
            saying: [Self.reading], in: period(of: .shipped(2701))
        ), store)
        let row = try #require(try context.fetch(FetchDescriptor<PracticeProgressRow>()).first)
        let kept = row.openingsJSON

        _ = Self.read(through: 4, at: Self.never, in: sitting, store)

        #expect(kept != nil)
        #expect(row.openingsJSON == kept)
        #expect(row.placeAyahID == 2, "nothing of the change is kept, and not only its openings")
        #expect(logs.errors.count == 1)
    }

    @Test func aSittingWhoseFirstActCannotBeWrittenLeavesNoRow() throws {
        let logs = LogBook()
        let (store, context) = try freshStore(logger: logs)

        _ = Self.read(through: 2, at: Self.never, in: Sitting(
            saying: [Self.reading], in: period(of: .shipped(2701))
        ), store)

        #expect(try count(of: RecitationRow.self, in: context) == 0)
        #expect(try count(of: PracticeProgressRow.self, in: context) == 0)
        #expect(logs.errors.count == 1)
    }

    private static func read(
        through ayahID: Int, at opening: Date, in sitting: Sitting, _ store: UserStores
    ) -> Sitting {
        store.sittings.record(
            .read(through: ayahID, range: range, opening: opening), on: reading.id, of: [reading], in: sitting
        )
    }
}
