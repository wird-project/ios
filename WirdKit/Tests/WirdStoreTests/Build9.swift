import WirdDomain
@testable import WirdStore

/// What `Fixtures/build-9.store` holds beside the values of `Build8`. Build 9's own code opened the store of build 8
/// and wrote these into it. Neither is ever changed.
enum Build9 {
    /// The last one's share was opened, and nothing of it is read yet.
    static let entries = Build8.entries.map {
        Entry(
            id: $0.id, programID: $0.programID, position: $0.position, time: $0.time, reminder: $0.reminder,
            isShareOpened: $0.id == Build8.entries[2].id
        )
    }

    /// Deleted from the first Collection, and not yet for good.
    static let deletedProgram = ContentID.own(Build8.id(16))
}
