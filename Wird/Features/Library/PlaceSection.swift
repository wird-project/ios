import SwiftUI
import WirdDomain
import WirdStore

/// Where a Program is kept: its Collection, and whether it is in My Wird.
struct PlaceSection: View {
    @Binding var draft: ProgramDraft
    let name: String

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(\.locale) private var locale
    @State private var isRemoving = false

    var body: some View {
        Section {
            NavigationLink {
                CollectionChoice(chosen: $draft.collectionID).toolbarVisibility(.hidden, for: .tabBar)
            } label: {
                LabeledContent("Collection") {
                    Text(verbatim: library.collectionName(draft.collectionID, in: locale))
                }
            }
            .disabled(library.ownCollections.isEmpty)
            Toggle("In My Wird", isOn: Binding { draft.isInMyWird && !isRemoving } set: { isOn in
                if !isOn, myWird.entries.contains(where: { $0.programID == draft.programInMyWird }) {
                    isRemoving = true
                } else {
                    draft.isInMyWird = isOn
                }
            })
            .removeFromMyWirdQuestion(name, isAsked: $isRemoving) { draft.isInMyWird = false }
        } footer: {
            switch (draft.isTimed, draft.isInMyWird) {
            case (true, true): Text("Its reminder and your own time of day are set in My Wird.")
            case (true, false): Text("Add it to show it at its time")
            case (false, true): Text("edit.kept-at-hand")
            case (false, false): Text("Add it to keep it at hand")
            }
        }
    }
}
