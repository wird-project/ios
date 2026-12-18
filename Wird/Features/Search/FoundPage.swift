import SwiftUI
import WirdDomain
import WirdStore

/// The page a result of the Library's search opens.
struct FoundPage: View {
    let opened: Opened
    let found: SearchFound
    let open: (Opened) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(NoteStore.self) private var notes

    enum Opened: Hashable {
        case program(ContentID)
        case collection(ContentID)
        case dhikr(Int)
        case note(UUID)
        case all(SearchFound.Kind)
    }

    var body: some View {
        switch opened {
        case let .program(id): ProgramView(id: id)
        case let .collection(id): CollectionView(id: id)
        case let .dhikr(id):
            let practice = Practice(adding: .dhikr(dhikrID: id))
            TextPage(practice: practice, words: corpus.words(of: practice, notes: notes), found: found.typed)
        case let .note(id): NoteScreen(note: id)
        case let .all(kind): AllFound(kind: kind, found: found, open: open)
        }
    }
}
