import SwiftUI
import WirdDomain
import WirdStore

/// Where a touch in the Library leads.
enum LibraryPlace: Hashable {
    case collection(ContentID)
    case mine
    case program(ContentID)
    case reading(ContentID, from: ContentID?, again: Bool = false)
    case notes
    case note(UUID)
}

/// The page a place in the Library opens.
struct LibraryPage: View {
    let place: LibraryPlace

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird

    var body: some View {
        switch place {
        case let .collection(id): CollectionView(id: id)
        case .mine: MyCollectionsView()
        case let .program(id): ProgramView(id: id)
        case .notes: NotesView()
        case let .note(id): NoteScreen(note: id)
        case let .reading(id, practiceID, again):
            if let program = library.programs.first(where: { $0.id == id }) {
                ReadingScreen(
                    program: program,
                    entry: myWird.programs.first { $0.program.id == id },
                    again: again,
                    start: practiceID
                )
            } else {
                ClosedPage()
            }
        }
    }
}

/// Puts a page on the stack this one is in, as a link would. A stack keeps its own, so it never counts as changed.
struct GoToAction: Equatable {
    var push: (LibraryPlace) -> Void = { _ in }

    func callAsFunction(_ place: LibraryPlace) {
        push(place)
    }

    static func == (_: Self, _: Self) -> Bool {
        true
    }
}

extension EnvironmentValues {
    @Entry var goTo = GoToAction()
}

extension View {
    /// The Library's pages in a stack. All go on its path: a link on a page that was pushed another way opens nothing.
    func libraryPages(push: @escaping (LibraryPlace) -> Void) -> some View {
        navigationDestination(for: LibraryPlace.self) { place in
            LibraryPage(place: place).environment(\.goTo, GoToAction(push: push))
        }
    }
}

/// Where a page's content was deleted on a page over it: it closes as soon as it is come back to.
struct ClosedPage: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Color.clear.onAppear { dismiss() }
    }
}
