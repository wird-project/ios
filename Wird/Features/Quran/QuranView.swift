import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The Qurʾān read freely: where it was left, the pages kept, and the whole of it by sūrah or by juzʾ.
struct QuranView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(Openings.self) private var openings
    @Environment(Corpus.self) private var corpus
    @Environment(QuranPlaceStore.self) private var places
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale

    /// `nil` for the Programs, which the tab opens on each time.
    @State private var list: MushafList?
    @State private var opening: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?
    @State private var path = NavigationPath()
    @State private var editing: ProgramDraft?
    @State private var isAdding = false
    @State private var hasShortStatusBar = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    QuranShelves(open: open)
                    if let list {
                        MushafSections(list: list) { open($0) }
                    } else {
                        QuranPrograms(
                            open: open,
                            ask: { newPeriod = $0 },
                            programPage: { path.append(LibraryPlace.program($0)) },
                            edit: { editing = library.draft(of: $0) },
                            add: { isAdding = true }
                        )
                    }
                }
                .padding(.vertical, 12)
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle("Qur’an")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Qur’an", selection: $list) {
                        Text("Programs").tag(MushafList?.none)
                        Text("Sūrahs").tag(MushafList?.some(.surahs))
                        Text("Juzʾ").tag(MushafList?.some(.juz))
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.large)
                    .frame(width: 270)
                    .offset(y: hasShortStatusBar ? 8 : 0)
                }
            }
            .libraryPages { path.append($0) }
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
        .onGeometryChange(for: Bool.self) { $0.safeAreaInsets.top < 30 } action: { hasShortStatusBar = $0 }
        .fullScreenCover(item: $opening) { QuranReader($0) }
        .newPeriodQuestion($newPeriod, opens: $opening)
        .onDisappear { list = nil }
    }

    private func open(_ entry: MyWirdEntry) {
        switch openings.open(entry.program, as: entry, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(share): opening = share
        case .words: path.append(LibraryPlace.reading(entry.program.id, from: nil))
        case nil: break
        }
    }

    private func open(_ place: MushafPlace, goingOnWith recent: RecentPlace? = nil) {
        opening = MushafOpening(place: place, recent: recent ?? places.recentPlace(onPage: place.page, in: corpus))
    }
}

#if DEBUG
    #Preview {
        QuranView().models(.preview(language: .english))
    }
#endif
