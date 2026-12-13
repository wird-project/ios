import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A Note opens to read; Edit turns the same page into its editor, and ✓ turns it back.
struct NoteScreen: View {
    var into: UUID?

    @State private var shown: UUID?
    @State private var isEditing: Bool

    init(note: UUID?, into: UUID? = nil) {
        self.into = into
        _shown = State(initialValue: note)
        _isEditing = State(initialValue: note == nil)
    }

    var body: some View {
        if let shown, !isEditing {
            NoteView(id: shown) { isEditing = true }
        } else {
            NotePage(note: shown, into: into) { id in
                shown = id
                isEditing = false
            }
        }
    }
}

/// A Note being read: whose it is and where it is kept, its words, and the Programs that read it.
struct NoteView: View {
    let id: UUID
    let edit: () -> Void

    @Environment(NoteStore.self) private var notes
    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var deleting: NoteText?

    var body: some View {
        if let note = notes.note(id: id), let set = notes.set(holding: id) {
            let programs = library.ownPrograms(reading: id)
            List {
                VStack(alignment: .leading, spacing: 10) {
                    Text(dotted: "note.place \(set.name)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    NoteWritten(note: note)
                }
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 0, trailing: 16))
                .listRowSeparator(.hidden)
                if !programs.isEmpty {
                    Text("Read in")
                        .font(.title3.bold())
                        .accessibilityAddTraits(.isHeader)
                        .listRowInsets(EdgeInsets(top: 30, leading: 16, bottom: 6, trailing: 16))
                        .listRowSeparator(.hidden)
                    ForEach(programs) { program in
                        NavigationLink(value: LibraryPlace.program(program.id)) {
                            ProgramRow(
                                program: program,
                                detail: program.detail(in: locale, isLarge: textSize.isAccessibilitySize)
                            )
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    }
                }
            }
            .listStyle(.plain)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("More", systemImage: "ellipsis") {
                        MoveNote(note: id)
                        Button("Copy Note", systemImage: "doc.on.doc") { copy(note) }
                        Divider()
                        Button("Delete Note", systemImage: "trash", role: .destructive) { deleting = note }
                    }
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit", action: edit)
                }
            }
            .deletingNote($deleting) { dismiss() }
        }
    }

    private func copy(_ note: NoteText) {
        UIPasteboard.general.string = [note.title, note.body].filter { !$0.isEmpty }.joined(separator: "\n\n")
        AccessibilityNotification.Announcement(String(localized: "Copied", locale: locale)).post()
    }
}

/// A Note's title and its words, each paragraph on the side its language begins and read on its own.
private struct NoteWritten: View {
    let note: NoteText

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                if note.title.isEmpty {
                    Text("Untitled Note").foregroundStyle(.secondary)
                } else {
                    written(note.title)
                }
            }
            .font(.title.bold())
            .accessibilityAddTraits(.isHeader)
            if !note.body.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(
                        Array(note.body.split(separator: "\n", omittingEmptySubsequences: false).enumerated()),
                        id: \.offset
                    ) { line in
                        written(line.element.isEmpty ? " " : String(line.element))
                            .accessibilityHidden(line.element.isEmpty)
                    }
                }
                .font(.body)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func written(_ words: String) -> some View {
        Text(verbatim: words)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, words.direction)
    }
}

/// «Move to…»: the Sets, the one holding the Note checked. Absent while there is only one.
struct MoveNote: View {
    let note: UUID

    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale

    var body: some View {
        if notes.sets.count > 1 {
            Menu("Move to…", systemImage: "folder") {
                Picker("Move to…", selection: Binding {
                    notes.set(holding: note)?.id
                } set: { chosen in
                    if let set = notes.sets.first(where: { $0.id == chosen }) {
                        notes.move(note, toSet: set.id)
                        announce(String(localized: "spoken.moved \(set.name)", locale: locale))
                    }
                }) {
                    ForEach(notes.sets) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                }
                .pickerStyle(.inline)
            }
        }
    }
}

extension View {
    /// Asks before a Note is deleted, naming how many Programs lose it.
    func deletingNote(_ note: Binding<NoteText?>, then done: @escaping () -> Void = {}) -> some View {
        modifier(DeletingNote(note: note, done: done))
    }
}

private struct DeletingNote: ViewModifier {
    @Binding var note: NoteText?
    let done: () -> Void

    @Environment(NoteStore.self) private var notes
    @Environment(LibraryStore.self) private var library

    func body(content: Content) -> some View {
        content.confirmationDialog(
            title,
            isPresented: Binding { note != nil } set: {
                if !$0 {
                    note = nil
                }
            },
            titleVisibility: .visible,
            presenting: note
        ) { note in
            Button("Delete Note", role: .destructive) {
                notes.delete(note.id)
                done()
            }
        } message: { note in
            Text("delete.note \(library.ownPrograms(reading: note.id).count)")
        }
    }

    private var title: Text {
        guard let note else { return Text(verbatim: "") }
        return note.title.isEmpty ? Text("Delete “\(Text("Untitled Note"))”?") : Text("Delete “\(note.title)”?")
    }
}

#if DEBUG
    #Preview("Read") {
        let models = AppModels.withNotes()
        NavigationStack { NoteScreen(note: models.stores.notes.all.first?.id) }.models(models)
    }

    #Preview("Written") {
        NavigationStack { NoteScreen(note: nil) }.models(.withNotes())
    }
#endif
