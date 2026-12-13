import SwiftUI
import WirdDomain
import WirdStore

/// The reader's Notes under their Sets, in the reader's order.
struct NotesView: View {
    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale
    @State private var isEditing = false
    @State private var writing: Writing?
    @State private var renaming: NoteSet?
    @State private var name = ""
    @State private var deletingSet: NoteSet?
    @State private var deletingNote: NoteText?
    @State private var search = ""
    /// What was typed when the typing last paused, which is what is looked for.
    @State private var searched = ""

    private struct Writing: Hashable, Identifiable {
        let into: UUID?
        var id: UUID? { into }
    }

    var body: some View {
        let rows = rows
        List {
            ForEach(rows) { row($0) }
                .onMove(perform: move)
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        }
        .listStyle(.plain)
        .environment(\.editMode, .constant(isEditing ? .active : .inactive))
        .overlay(alignment: .top) {
            if notes.sets.isEmpty {
                ScrollView {
                    EmptyWords(title: "No Notes", line: "Write your own words, to read within your Programs.") {
                        Button("New Note") { writing = Writing(into: nil) }
                    }
                }
            } else if isSearching, rows.isEmpty {
                EmptyWords(title: "No Results for “\(searched)”", line: "Check the spelling, or try another word.")
                    .accessibilityElement(children: .combine)
            }
        }
        .saysFound(found(rows), typed: isSearching ? searched : "")
        .navigationTitle("My Notes")
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search My Notes")
        .task(id: search) {
            if !search.isEmpty {
                try? await Task.sleep(for: SearchIndex.typingPause)
            }
            if !Task.isCancelled {
                searched = search
            }
        }
        .toolbar { bar }
        .navigationDestination(item: $writing) { NoteScreen(note: nil, into: $0.into) }
        .alert("Rename Set", isPresented: Binding { renaming != nil } set: {
            if !$0 {
                renaming = nil
            }
        }) {
            TextField("Name this Set", text: $name)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                if let renaming, !name.allSatisfy(\.isWhitespace) {
                    notes.renameSet(renaming.id, name: name)
                }
            }
        }
        .confirmationDialog(
            deletingSet.map { Text("Delete “\($0.name)”?") } ?? Text(verbatim: ""),
            isPresented: Binding { deletingSet != nil } set: {
                if !$0 {
                    deletingSet = nil
                }
            },
            titleVisibility: .visible,
            presenting: deletingSet
        ) { set in
            Button("Delete Set", role: .destructive) { withAnimation { notes.deleteSet(set.id) } }
        } message: { set in
            let reach = notes.deletionReach(ofSet: set.id)
            if reach.practices > 0 {
                Text("delete.set-in-programs \(reach.notes)")
            } else {
                Text("delete.set \(reach.notes)")
            }
        }
        .deletingNote($deletingNote)
    }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .confirm) { withAnimation { isEditing = false } }
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Button("New Note", systemImage: "plus") { writing = Writing(into: nil) }
            }
            if !notes.sets.isEmpty {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") { withAnimation { isEditing = true } }
                }
            }
        }
    }

    // MARK: - The rows

    private var isSearching: Bool { !SearchText.key(searched).isEmpty }

    private var rows: [NotesRow] {
        let sets = notes.sets.map { (set: $0, notes: notes.notes(in: $0.id)) }
        return isSearching ? NotesRow.found(searched, in: sets) : NotesRow.all(sets, isEditing: isEditing)
    }

    /// What VoiceOver hears of a search.
    private func found(_ rows: [NotesRow]) -> String {
        if case let .total(count) = rows.first {
            String(localized: "notes \(count)", locale: locale)
        } else {
            nothingFound(searched, in: locale)
        }
    }

    @ViewBuilder private func row(_ row: NotesRow) -> some View {
        switch row {
        case let .set(set):
            heading(set)
                .listRowSeparator(.hidden)
        case let .note(note):
            line(note)
        case .empty:
            EmptyWords(title: "No Notes", line: "Notes you add to this Set appear here.")
                .padding(.bottom, 8)
                .moveDisabled(true)
                .listRowSeparator(.hidden)
        case let .add(set):
            Button { writing = Writing(into: set.id) } label: {
                Label("New Note", systemImage: "plus")
                    .foregroundStyle(.tint)
                    .frame(minHeight: 36)
            }
            .accessibilityLabel(Text("spoken.new-note \(set.name)"))
            .moveDisabled(true)
            .listRowSeparator(.hidden, edges: .bottom)
        case let .total(count):
            Text("notes \(count)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .moveDisabled(true)
                .listRowSeparator(.hidden)
        case let .found(set, count):
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: set.name).font(.title2.bold())
                Spacer()
                Text("notes \(count)").font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.top, set.id == notes.sets.first?.id ? 0 : 14)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            .moveDisabled(true)
            .listRowSeparator(.hidden)
        case let .hit(note):
            NavigationLink(value: LibraryPlace.note(note.id)) {
                FoundInNotes(note: note, typed: searched)
            }
            .moveDisabled(true)
        }
    }

    private func line(_ note: NoteText) -> some View {
        Group {
            if isEditing {
                NoteRow(note: note)
            } else {
                NavigationLink(value: LibraryPlace.note(note.id)) {
                    NoteRow(note: note)
                }
            }
        }
        .moveDisabled(!isEditing)
        .swipeActions {
            Button("notes.delete", role: .destructive) { deletingNote = note }
        }
        .contextMenu {
            MoveNote(note: note.id)
            Button("Delete Note", systemImage: "trash", role: .destructive) { deletingNote = note }
        }
    }

    private func heading(_ set: NoteSet) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: set.name)
                .font(.title2.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            if !isEditing, !isSearching {
                Menu {
                    Button("Rename", systemImage: "pencil") {
                        name = set.name
                        renaming = set
                    }
                    Button("Delete Set", systemImage: "trash", role: .destructive) { deletingSet = set }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title2)
                        .foregroundStyle(Color(.secondaryLabel))
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                }
                .accessibilityLabel("More")
                .accessibilityValue(Text(verbatim: set.name))
            }
        }
        .padding(.top, set.id == notes.sets.first?.id ? 0 : 14)
        .padding(.bottom, 4)
        .moveDisabled(!isEditing)
    }

    // MARK: - Edit

    private func move(from places: IndexSet, to place: Int) {
        let placed = rows.compactMap { row -> NotesRow.Placed? in
            switch row {
            case let .set(set): .set(set.id)
            case let .note(note): .note(note.id)
            default: nil
            }
        }
        guard places.count == 1, let from = places.first,
              let layout = NotesRow.arranged(placed, from: from, to: place)
        else {
            return
        }
        withAnimation { notes.arrange(layout) }
    }
}

#if DEBUG
    #Preview("Notes") {
        NavigationStack { NotesView() }.models(.withNotes())
    }

    #Preview("None") {
        NavigationStack { NotesView() }.models(.bundledPreview(language: .english))
    }
#endif
