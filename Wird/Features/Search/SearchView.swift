import os
import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The whole app's search: before a letter is typed, the reader's own recent searches; then what was found, kind by
/// kind, never ranked across kinds.
struct SearchView: View {
    @Environment(Corpus.self) private var corpus
    @Environment(Openings.self) private var openings
    @Environment(SearchIndex.self) private var index
    @Environment(LibraryStore.self) private var library
    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale
    @State private var search = ""
    @State private var scope = SearchFound.Scope.all
    @State private var path = NavigationPath()
    @State private var mushaf: MushafOpening?
    @State private var found: SearchFound?
    @AppStorage(SettingKey.recentSearches) private var recent = RecentSearches()

    enum Opened: Hashable {
        case program(ContentID)
        case collection(ContentID)
        case ayah(Int)
        case dhikr(Int)
        case note(UUID)
        case all(SearchFound.Kind)
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if let found {
                    SearchResults(found: found, scope: $scope, open: open) { search = $0 }
                } else if search.isEmpty, !recent.words.isEmpty {
                    RecentSearchesList(recent: $recent) {
                        search = $0
                        recent.keep($0)
                    }
                }
            }
            .listStyle(.plain)
            .optionalBar(edge: .top) {
                if let found, !found.isEmpty, found.missing == nil {
                    Picker("Search", selection: $scope) {
                        Text("All").tag(SearchFound.Scope.all)
                        Text("Programs").tag(SearchFound.Scope.programs)
                        Text("Texts").tag(SearchFound.Scope.texts)
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.large)
                    .padding(EdgeInsets(top: 6, leading: 16, bottom: 2, trailing: 16))
                }
            }
            .onSubmit(of: .search) { recent.keep(search) }
            .navigationDestination(for: Opened.self, destination: screen)
            .libraryPages { path.append($0) }
            .fullScreenCover(item: $mushaf) { QuranReader($0) }
        }
        .searchable(text: $search, prompt: "Programs and texts")
        .saysFound(found?.said(in: scope, locale: locale) ?? "", typed: found?.typed ?? "")
        .task(id: "\(search)\u{0}\(path.isEmpty)") { await find(search.trimmingCharacters(in: .whitespaces)) }
    }

    @ViewBuilder private func screen(_ opened: Opened) -> some View {
        switch opened {
        case let .program(id): ProgramView(id: id).onAppear { recent.keep(search) }
        case let .collection(id): CollectionView(id: id).onAppear { recent.keep(search) }
        case let .dhikr(id): dhikr(id)
        case let .note(id): NoteScreen(note: id)
        case let .all(kind): AllFound(kind: kind, found: found ?? SearchFound(), open: open)
        case .ayah: EmptyView()
        }
    }

    private func dhikr(_ id: Int) -> some View {
        let practice = Practice(adding: .dhikr(dhikrID: id))
        return TextPage(practice: practice, words: corpus.words(of: practice, notes: notes), found: found?.typed ?? "")
    }

    /// A text opened is worth finding again; a kind shown whole is still the same search.
    private func open(_ opened: Opened) {
        if case .all = opened {
            path.append(opened)
            return
        }
        recent.keep(search)
        if case let .ayah(id) = opened {
            mushaf = openings.mushaf(at: .quranAyah(ayahID: id))
        } else {
            path.append(opened)
        }
    }

    /// What was typed is searched once the reader pauses, and away from the screen, which keeps what it last found
    /// until then.
    private func find(_ typed: String) async {
        guard !typed.isEmpty else {
            found = nil
            return
        }
        try? await Task.sleep(for: SearchIndex.typingPause)
        guard !Task.isCancelled else { return }
        let interval = OSSignposter.search.beginInterval("Find", "\(typed.count) letters")
        defer { OSSignposter.search.endInterval("Find", interval) }
        let sources = await SearchSources(
            texts: index.prepare(), parts: corpus.parts,
            collections: library.ownCollections,
            programs: library.ownCollections.flatMap { library.ownPrograms(in: $0.id) } + library.shippedPrograms,
            notes: notes.all
        )
        let found = await sources.found(typed)
        guard !Task.isCancelled else { return }
        if self.found?.typed != typed {
            scope = .all
        }
        self.found = found
    }
}

#if DEBUG
    #Preview {
        SearchView().models(.bundledPreview(language: .english))
    }
#endif
