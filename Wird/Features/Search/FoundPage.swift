import SwiftUI
import WirdDomain
import WirdStore

/// The page a search's result opens, for the Search tab and the Library alike. An āyah has none: the muṣḥaf opens over
/// the tab.
struct FoundPage: View {
    let opened: SearchView.Opened
    let found: SearchFound
    let open: (SearchView.Opened) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(NoteStore.self) private var notes

    var body: some View {
        switch opened {
        case let .program(id): ProgramView(id: id)
        case let .collection(id): CollectionView(id: id)
        case let .dhikr(id):
            let practice = Practice(adding: .dhikr(dhikrID: id))
            TextPage(practice: practice, words: corpus.words(of: practice, notes: notes), found: found.typed)
        case let .note(id): NoteScreen(note: id)
        case let .all(kind): AllFound(kind: kind, found: found, open: open)
        case .ayah: EmptyView()
        }
    }
}
