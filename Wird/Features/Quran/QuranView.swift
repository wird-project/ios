import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The Qurʾān tab: the Programs that read it, where it was left and the āyāt kept, and the whole of it by sūrah or by
/// juzʾ, searched in place.
struct QuranView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(Openings.self) private var openings
    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale

    /// Sūrahs each time the tab opens.
    @State private var list = MushafList.surahs
    @State private var typed = ""
    @State private var opening: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?
    @State private var path = NavigationPath()
    @State private var editing: ProgramDraft?
    @State private var isAdding = false
    @State private var isShowingSettings = false

    private struct HistoryRoute: Hashable {}

    /// A sitting of History gone on with in its own entry of My Wird, as Today goes on with it.
    private struct GoneOn: Hashable {
        let programID: ContentID
        let entryID: UUID?
    }

    var body: some View {
        let typed = typed.trimmingCharacters(in: .whitespaces)
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if typed.isEmpty {
                        landing
                        switcher
                        LazyVStack(alignment: .leading, spacing: 20) {
                            MushafSections(list: list) { open($0) }
                        }
                        .padding(.top, 20)
                    } else {
                        MushafFinds(typed: typed) { open($0, finding: $1) }
                    }
                }
                .padding(.bottom, 12)
                .background(LargeTitleUnfolding())
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle("Qur’an")
            .toolbar {
                PageBar(settings: { isShowingSettings = true }, history: { path.append(HistoryRoute()) })
            }
            .searchable(
                text: $typed, placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: Text("Sūrah, juzʾ, ḥizb, page or word")
            )
            .libraryPages { path.append($0) }
            .navigationDestination(for: HistoryRoute.self) { _ in
                HistoryView(
                    goOn: { path.append(GoneOn(programID: $0.programID, entryID: $0.entryID)) },
                    goTo: { path.append(LibraryPlace.program($0)) }
                )
            }
            .navigationDestination(for: GoneOn.self) { gone in
                if let program = library.programs.first(where: { $0.id == gone.programID }) {
                    ReadingScreen(program: program, entry: myWird.programs.first { $0.id == gone.entryID })
                } else {
                    ClosedPage()
                }
            }
            .sheet(isPresented: $isShowingSettings) { SettingsView() }
            .navigationDestination(item: $editing) { ProgramEditor($0) }
            .navigationDestination(isPresented: $isAdding) {
                QuranList(held: [], add: { _ in })
                    .environment(\.making, Making(isReading: true, collection: nil) { draft in
                        isAdding = false
                        if let id = library.keep(draft, in: locale) {
                            reminders.askToRemind(of: id)
                            path.append(LibraryPlace.program(id))
                        }
                    })
                    .toolbarVisibility(.hidden, for: .tabBar)
            }
            .navigationDestination(for: BookmarksView.Route.self) { _ in
                BookmarksView { open($0) }
            }
        }
        .fullScreenCover(item: $opening) { QuranReader($0) }
        .newPeriodQuestion($newPeriod, opens: $opening)
        .onDisappear { list = .surahs }
    }

    /// What the tab shows above the lists until something is searched: the Programs and Bookmarks.
    private var landing: some View {
        VStack(alignment: .leading, spacing: 20) {
            QuranPrograms(
                open: open,
                ask: { newPeriod = $0 },
                programPage: { path.append(LibraryPlace.program($0)) },
                edit: { editing = library.draft(of: $0) },
                add: { isAdding = true }
            )
            QuranShelves { open($0, goingOnWith: $1) }
        }
        .padding(.bottom, 12)
    }

    /// Sūrahs | Juzʾ, right above the list it switches.
    private var switcher: some View {
        Picker("Qur’an", selection: $list) {
            Text("Sūrahs").tag(MushafList.surahs)
            Text("Juzʾ").tag(MushafList.juz)
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .padding(.horizontal, 16)
        .padding(.top, 20)
    }

    private func open(_ entry: MyWirdEntry) {
        switch openings.open(entry.program, as: entry, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(share): opening = share
        case .words: path.append(LibraryPlace.reading(entry.program.id, from: nil))
        case nil: break
        }
    }

    private func open(_ place: MushafPlace, goingOnWith recent: RecentPlace? = nil, finding typed: String? = nil) {
        opening = MushafOpening(
            place: place, recent: recent ?? places.recentPlace(onPage: place.page, in: corpus), typed: typed
        )
    }
}

#if DEBUG
    #Preview {
        QuranView().models(.preview(language: .english))
    }
#endif
