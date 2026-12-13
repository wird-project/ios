import SwiftUI
import WirdDomain
import WirdStore

/// The reader's own Notes, New Note first. One the Program holds is marked so, and can be added again.
struct NotesList: View {
    let held: [Practice]
    let add: (Practice) -> Void

    @Environment(NoteStore.self) private var store
    @Environment(\.making) private var making
    @Environment(\.locale) private var locale
    @State var search = ""
    @State private var adding: Practice?
    @State private var isWriting = false

    var body: some View {
        let notes = store.all
        let query = SearchQuery(search)
        let found = query.key.isEmpty ? notes : notes.saying(query)
        Group {
            if notes.isEmpty {
                ScrollView {
                    EmptyWords(title: "No Notes", line: "Write your own words, to read within your Programs.") {
                        Button("New Note") { isWriting = true }
                    }
                }
                .background(Color(.systemGroupedBackground))
            } else {
                List {
                    if found.isEmpty {
                        EmptyWords(
                            title: "No Results for “\(search)”",
                            line: """
                            Searched your Notes only. Check the spelling, or try another word. You can also write your \
                            own words as a Note.
                            """
                        ) {
                            Button("New Note") { isWriting = true }
                        }
                        .listRowBackground(Color.clear)
                    } else {
                        list(found)
                    }
                }
                .listStyle(.insetGrouped)
                .searchable(
                    text: $search,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search Notes"
                )
                .saysFound(said(found.count), typed: query.key)
            }
        }
        .navigationTitle("My Notes")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $isWriting) {
            NotePage(note: nil) { id in
                isWriting = false
                adding = Practice(adding: .note(noteID: id))
            }
        }
        .navigationDestination(item: $adding) {
            AddingPage(practice: $0, add: add).environment(\.making, making)
        }
    }

    private func said(_ count: Int) -> String {
        count == 0
            ? nothingFound(
                search,
                """
                Searched your Notes only. Check the spelling, or try another word. You can also write your own words \
                as a Note.
                """,
                in: locale
            )
            : String(localized: "notes \(count)", locale: locale)
    }

    @ViewBuilder private func list(_ found: [NoteText]) -> some View {
        Section {
            Button("New Note", systemImage: "plus") { isWriting = true }
        } header: {
            Text(
                making == nil
                    ? "Tap a Note to set its count, then add it."
                    : "Tap a Note to choose it. Its count comes next."
            )
            .font(.footnote)
            .textCase(nil)
        }
        Section {
            ForEach(found, content: row)
        }
    }

    private func row(_ note: NoteText) -> some View {
        Button {
            adding = Practice(adding: .note(noteID: note.id))
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                NoteWords(note: note).foregroundStyle(Color(.label))
                if held.contains(where: { $0.selection == .note(noteID: note.id) }) {
                    InThisProgram()
                }
            }
        }
    }
}

/// A Note by its title, then the start of its words.
struct NoteWords: View {
    let note: NoteText

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Group {
                if note.title.isEmpty {
                    Text("Untitled Note")
                } else {
                    Text(verbatim: note.title)
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if !note.body.isEmpty {
                Excerpt(words: Text(verbatim: note.body), lines: 2)
            }
        }
    }
}
