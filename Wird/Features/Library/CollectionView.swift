import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A Collection read: its book, its name and who it is by, its description, then its Programs. The reader's own is
/// changed here too: its Programs on the list, its details in a sheet.
struct CollectionView: View {
    let id: ContentID

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(Reminders.self) private var reminders
    @Environment(SearchIndex.self) private var index
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.goTo) private var goTo

    @State private var search = ""
    /// Whether the page was just opened. It also appears again after another tab or a page over it.
    @State private var isNew = true
    @State private var editMode = EditMode.inactive
    @State private var isEditingDetails = false
    @State private var isDeleting = false
    @State private var editing: ProgramDraft?
    @State private var isNameShown = true
    @State private var isMaking = false

    var body: some View {
        if let page {
            Group {
                if page.own == nil {
                    list(page)
                        .searchable(
                            text: $search,
                            placement: .navigationBarDrawer(displayMode: .always),
                            prompt: "Search this Collection"
                        )
                } else {
                    list(page)
                }
            }
            .navigationTitle(isNameShown ? "" : page.name?.text ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { bar(page) }
            .sheet(isPresented: $isEditingDetails) { EditCollectionSheet(collection: page.own) }
            .navigationDestination(item: $editing) { ProgramEditor($0) }
            .navigationDestination(isPresented: $isMaking) {
                NewProgramPage(collection: id) { program in
                    isMaking = false
                    goTo(.program(program))
                }
            }
            .onAppear {
                if isNew {
                    library.finishDeleting(in: id)
                }
                isNew = false
            }
        }
    }

    private func list(_ page: Page) -> some View {
        List {
            if search.isEmpty {
                Section { top(page) }
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets())
            }
            Section { programs(page) }
                .listRowInsets(.horizontal, 16)
        }
        .listStyle(.plain)
        .listSectionMargins(.vertical, 0)
        .environment(\.defaultMinListHeaderHeight, 0)
        .environment(\.editMode, $editMode)
    }

    @ViewBuilder private func programs(_ page: Page) -> some View {
        if page.own != nil, page.programs.isEmpty {
            EmptyWords(title: "No Programs", line: "Your Programs appear here.")
                .listRowSeparator(.hidden)
        } else if page.own == nil, page.programs.isEmpty {
            EmptyWords(title: "No Results for “\(search)”", line: "Check the spelling, or try another word.")
                .listRowSeparator(.hidden)
        } else if page.own == nil {
            ForEach(page.programs) { row($0, on: page) }
        } else {
            ForEach(page.programs) { row($0, on: page) }
                .onMove { move(page.programs, $0, $1) }
                .onDelete { offsets in
                    for offset in offsets {
                        delete(page.programs[offset])
                    }
                }
        }
        if page.own != nil, editMode == .inactive {
            AddProgramButton { isMaking = true }
                .listRowSeparator(.hidden)
                .listRowInsets(.vertical, 8)
        }
    }

    // MARK: - The page

    private struct Page {
        let name: (text: String, isArabic: Bool)?
        let byline: Text
        let summary: String?
        let colour: CollectionColour
        let own: OwnCollection?
        let shipped: ShippedCollection?
        let programs: [Program]
        let count: Int
    }

    private var page: Page? {
        if let own = library.ownCollections.first(where: { $0.id == id }) {
            let programs = library.ownPrograms(in: id)
            return Page(
                name: (own.name, false), byline: Text("Private"), summary: own.summary, colour: own.colour,
                own: own, shipped: nil, programs: programs, count: programs.count
            )
        }
        guard let collection = library.shippedCollections.first(where: { .shipped($0.id) == id }) else { return nil }
        let programs = library.shippedPrograms
            .filter { $0.collectionID == collection.id && !$0.practices.isEmpty }
        let byline = [collection.nameMeaning, collection.author].compactMap(\.self).joined(separator: " · ")
        return Page(
            name: collection.display(arabicUI: false), byline: Text(verbatim: byline), summary: collection.summary,
            colour: collection.colour.flatMap(CollectionColour.init) ?? .rosewood,
            own: nil, shipped: collection, programs: index.programs(programs, matching: search),
            count: programs.count
        )
    }

    private func top(_ page: Page) -> some View {
        VStack(spacing: 0) {
            CollectionCover(name: page.name?.text, colour: page.colour)
                .padding(.top, 12)
            VStack(spacing: 2) {
                page.name.map { Text.name($0) }
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                page.byline
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding(EdgeInsets(top: 22, leading: 16, bottom: 0, trailing: 16))
            .accessibilityElement(children: .combine)
            .onScrollVisibilityChange(threshold: 0.01) { isNameShown = $0 }
            if let summary = page.summary {
                CutText(text: summary)
                    .padding(EdgeInsets(top: 20, leading: 16, bottom: 4, trailing: 16))
            }
            programsHeading(page)
        }
        .frame(maxWidth: .infinity)
    }

    private func programsHeading(_ page: Page) -> some View {
        HStack(alignment: .firstTextBaseline) {
            HStack(alignment: .firstTextBaseline) {
                Text("Programs").font(.headline)
                Spacer()
                if page.own == nil {
                    Text(page.count, format: .number.locale(locale))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if page.own != nil, !page.programs.isEmpty {
                Button(editMode.isEditing ? "Done" : "Edit") {
                    withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(editMode.isEditing ? Text("Done") : Text("\(Text("Edit")), \(Text("Programs"))"))
            }
        }
        .padding(EdgeInsets(top: 22, leading: 16, bottom: 6, trailing: 16))
    }

    // MARK: - The rows

    private func row(_ program: Program, on page: Page) -> some View {
        let entry = myWird.programs.first { $0.program.id == program.id }
        return NavigationLink(value: LibraryPlace.program(program.id)) {
            ProgramRow(program: program, detail: detail(program, isInMyWird: entry != nil))
        }
        .contextMenu {
            if page.own != nil {
                Button("Edit Program", systemImage: "pencil") { editing = library.draft(of: program.id) }
                Button("Delete Program", systemImage: "trash", role: .destructive) {
                    withAnimation { delete(program) }
                }
            } else {
                if entry == nil {
                    Button("Add to My Wird", systemImage: "plus") { reminders.addToMyWird(program) }
                }
                if let shared = program.shared(from: page.shipped, in: locale) {
                    ShareLink(item: shared) { Label("Share", systemImage: "square.and.arrow.up") }
                }
            }
        }
    }

    private func detail(_ program: Program, isInMyWird: Bool) -> Text {
        let isLarge = textSize.isAccessibilitySize
        if isInMyWird, let start = program.schedule?.start(in: locale) {
            let when = Text("\(start), \(Text("In My Wird"))")
            return Text("facts.in-wird \(start) \(program.kinds)")
                .accessibilityLabel(Text("\(when), \(program.kinds)"))
        }
        return program.detail(in: locale, isLarge: isLarge)
    }

    // MARK: - The bar

    @ToolbarContentBuilder private func bar(_ page: Page) -> some ToolbarContent {
        if let last = library.lastDeleted(in: id) {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Undo", systemImage: "arrow.uturn.backward") {
                    withAnimation { library.undelete(last) }
                }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
        ToolbarItem(placement: .topBarTrailing) {
            if let own = page.own {
                Menu("More", systemImage: "ellipsis") {
                    Button("Edit Collection", systemImage: "pencil") { isEditingDetails = true }
                    Button("Delete Collection", systemImage: "trash", role: .destructive) { isDeleting = true }
                }
                .confirmationDialog(
                    Text("Delete “\(own.name)”?"), isPresented: $isDeleting, titleVisibility: .visible
                ) {
                    Button("Delete Collection", role: .destructive) {
                        dismiss()
                        library.deleteCollection(own.id)
                    }
                } message: {
                    Text("delete.collection \(page.count)")
                }
            } else if let shipped = page.shipped {
                ShareLink(item: shared(shipped)) { Label("Share", systemImage: "square.and.arrow.up") }
            }
        }
    }

    // MARK: - Acts

    /// Undo has it back until the page is left.
    private func delete(_ program: Program) {
        library.deleteForNow(program.id)
        if library.ownPrograms(in: id).isEmpty {
            editMode = .inactive
        }
    }

    private func move(_ programs: [Program], _ places: IndexSet, _ place: Int) {
        var ids = programs.map(\.id)
        ids.move(fromOffsets: places, toOffset: place)
        library.reorderPrograms(ids, in: id)
    }

    private func shared(_ collection: ShippedCollection) -> String {
        [
            collection.display(arabicUI: false)?.text,
            [collection.nameMeaning, collection.author].compactMap(\.self).joined(separator: " · "),
        ]
        .compactMap(\.self).joined(separator: "\n")
    }
}

#if DEBUG
    #Preview("A book's") {
        NavigationStack { CollectionView(id: .shipped(1)) }.models(.bundledPreview(language: .english))
    }
#endif
