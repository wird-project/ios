import SwiftUI
import Testing
@testable import Wird
import WirdDomain
import WirdStore

/// What VoiceOver hears of a Note being written.
extension OnScreen {
    @MainActor
    struct NotePageTests {
        @Test func theFieldsKeepTheirNamesOnceTheyHoldWords() async throws {
            let app = AppModels.withNotes()
            let note = try #require(app.stores.notes.all.first { !$0.title.isEmpty && !$0.body.isEmpty })

            try await Screen.show(NavigationStack { NotePage(note: note.id) { _ in } }, in: app) { screen in
                _ = try await comes { screen.said.contains("Title") && screen.said.contains("Note") }
                #expect(screen.said.contains("Title"))
                #expect(screen.said.contains("Note"))
            }
        }
    }
}
