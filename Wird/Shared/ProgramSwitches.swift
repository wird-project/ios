import SwiftUI
import WirdDomain
import WirdStore

/// The Programs to choose from, searched, under their Collections, a switch each.
struct ProgramSwitches<Top: View>: View {
    /// Whether the reader's own Collections come first.
    let includesOwn: Bool
    /// Where a row's «Go to Program» leads; without it a row has none.
    var goTo: ((ContentID) -> Void)?
    /// What is searched, where the page has a field of its own.
    var typed: Binding<String>?
    let isOn: (Program) -> Binding<Bool>
    /// What stands above the Collections while nothing is searched.
    @ViewBuilder let top: () -> Top

    @Environment(LibraryStore.self) private var library
    @Environment(SearchIndex.self) private var index
    @Environment(\.locale) private var locale

    @State private var ownSearch = ""

    private var search: String { typed?.wrappedValue ?? ownSearch }

    private struct Collection: Identifiable {
        let id: ContentID
        let name: String
        let programs: [Program]
    }

    var body: some View {
        let found = collections
        List {
            if search.isEmpty {
                top()
            }
            ForEach(found) { collection in
                Section(collection.name) {
                    ForEach(collection.programs) { row($0) }
                }
            }
        }
        .tint(.accentColor)
        .overlay(alignment: .top) {
            if found.isEmpty, !search.isEmpty {
                EmptyWords(title: "No Results for “\(search)”", line: "Check the spelling, or try another word.")
                    .padding(.top, 24)
                    .accessibilityElement(children: .combine)
            }
        }
        .modifier(OwnSearch(text: typed == nil ? $ownSearch : nil))
        .saysFound(spoken(found.reduce(0) { $0 + $1.programs.count }), typed: search)
    }

    private func spoken(_ count: Int) -> String {
        count == 0 ? nothingFound(search, in: locale) : String(localized: "\(count) Programs", locale: locale)
    }

    /// The reader's own first, then the shipped ones, in the corpus order.
    private var collections: [Collection] {
        let own = includesOwn
            ? library.ownCollections.map {
                Collection(
                    id: $0.id, name: $0.name,
                    programs: index.programs(library.ownPrograms(in: $0.id), matching: search)
                )
            }
            : []
        let programs = index.programs(library.shippedPrograms, matching: search)
        let shipped = library.shippedCollections.map { collection in
            Collection(
                id: .shipped(collection.id),
                name: collection.display(arabicUI: locale.language.languageCode == .arabic)?.text ?? "",
                programs: programs.filter { $0.collectionID == collection.id }
            )
        }
        return (own + shipped).filter { !$0.programs.isEmpty }
    }

    @ViewBuilder
    private func row(_ program: Program) -> some View {
        let toggle = Toggle(isOn: isOn(program)) {
            ProgramRow(program: program, detail: program.schedule.map { Text(verbatim: TimeWords(locale).hours($0)) })
        }
        if let goTo {
            toggle
                .contextMenu {
                    Button("Go to Program", systemImage: "arrow.forward.circle") { goTo(program.id) }
                }
                .accessibilityActions {
                    Button("Go to Program") { goTo(program.id) }
                }
        } else {
            toggle
        }
    }
}

/// The system's own search, where the page does not bring a field.
private struct OwnSearch: ViewModifier {
    let text: Binding<String>?
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View {
        if let text {
            content.searchable(
                text: text, placement: .navigationBarDrawer(displayMode: .always),
                prompt: textSize.isAccessibilitySize ? Text("Search") : Text("Search Programs")
            )
        } else {
            content
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        NavigationStack {
            ProgramSwitches(includesOwn: true, isOn: { _ in .constant(true) }, top: { EmptyView() })
        }
    }
#endif
