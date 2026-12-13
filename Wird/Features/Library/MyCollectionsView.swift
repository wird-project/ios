import SwiftUI
import WirdDomain
import WirdStore

/// Every Collection of the reader's.
struct MyCollectionsView: View {
    @Environment(LibraryStore.self) private var library
    @State private var search = ""
    @State private var isMaking = false

    var body: some View {
        List(found) {
            LibraryRow(own: $0, programs: library.ownPrograms(in: $0.id).count)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .navigationLinkIndicatorVisibility(.hidden)
        }
        .listStyle(.plain)
        .overlay(alignment: .top) {
            if found.isEmpty, !search.isEmpty {
                EmptyWords(title: "No Results for “\(search)”", line: "Check the spelling, or try another word.")
            }
        }
        .searchable(
            text: $search,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search My Collections"
        )
        .navigationTitle("My Collections")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Collection", systemImage: "plus") { isMaking = true }
            }
        }
        .sheet(isPresented: $isMaking) { EditCollectionSheet() }
    }

    private var found: [OwnCollection] {
        library.ownCollections.filter { search.isEmpty || $0.name.localizedStandardContains(search) }
    }
}

#if DEBUG
    #Preview {
        NavigationStack { MyCollectionsView() }.models(.withNotes())
    }
#endif
