import SwiftUI
import WirdDomain
import WirdStore

extension MyWirdStore {
    /// Takes a Program out of My Wird at once, and says so.
    func remove(_ entry: MyWirdEntry, saidIn locale: Locale) {
        withAnimation { remove(entry.id) }
        entry.program.announceRemoval(in: locale)
    }
}

/// Puts back what was just taken out of My Wird, until the page it was done on is left.
struct UndoRemoval: ToolbarContent {
    let myWird: MyWirdStore
    let placement: ToolbarItemPlacement

    var body: some ToolbarContent {
        if myWird.canUndoRemoval {
            ToolbarItem(placement: placement) {
                Button("Undo", systemImage: "arrow.uturn.backward") {
                    withAnimation { myWird.undoRemoval() }
                }
            }
        }
    }
}

/// Takes VoiceOver to the row of an entry that Undo put back.
struct HeardOnceBack: ViewModifier {
    let id: UUID

    @Environment(MyWirdStore.self) private var myWird
    @AccessibilityFocusState private var isHeard: Bool

    func body(content: Content) -> some View {
        content
            .accessibilityFocused($isHeard)
            .task {
                guard myWird.broughtBack == id else { return }
                myWird.broughtBack = nil
                // The row comes in, and Undo leaves the bar, for half a second.
                try? await Task.sleep(for: .seconds(0.8))
                isHeard = true
            }
    }
}
