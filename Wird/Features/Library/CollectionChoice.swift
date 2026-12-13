import SwiftUI
import WirdDomain
import WirdStore

/// The reader's own Collections, the one chosen ticked. A tap chooses another.
struct CollectionChoice: View {
    @Binding var chosen: ContentID?

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List(library.ownCollections) { collection in
            let isChosen = collection.id == chosen
            Button {
                chosen = collection.id
                dismiss()
            } label: {
                HStack {
                    Text(verbatim: collection.name).foregroundStyle(Color(.label))
                    Spacer()
                    if isChosen {
                        Image(systemName: "checkmark")
                            .font(.body.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(.rect)
            }
            .accessibilityAddTraits(isChosen ? .isSelected : [])
        }
        .tint(.accentColor)
        .navigationTitle("My Collections")
        .navigationBarTitleDisplayMode(.inline)
    }
}
