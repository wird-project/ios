import SwiftUI
import WirdDomain
import WirdStore

/// A Note written or changed: the Set that holds it, its title and its words, kept as they are typed. ✓ hands it back;
/// a new Note left blank is not kept.
struct NotePage: View {
    /// None for a new Note.
    let note: UUID?
    var into: UUID?
    let kept: (UUID) -> Void

    @Environment(NoteStore.self) private var notes
    @Environment(LibraryStore.self) private var library
    @State private var made: UUID?
    @State private var set: UUID?
    /// A Set named before the Note has a word, which is made with it. Chosen while `set` is `nil`.
    @State private var newSet: String?
    @State private var madeSet: UUID?
    @State private var isRead = false
    @State private var title = ""
    @State private var written = ""
    @State private var naming = false
    @State private var setName = ""
    @FocusState private var isTitle: Bool

    private var id: UUID? { note ?? made }
    private var isBlank: Bool { title.allSatisfy(\.isWhitespace) && written.allSatisfy(\.isWhitespace) }

    var body: some View {
        List {
            Section {
                Menu {
                    Picker("Set", selection: $set) {
                        if notes.sets.isEmpty || newSet != nil && madeSet == nil {
                            Label { unmadeSet } icon: { Image(systemName: "folder") }.tag(UUID?.none)
                        }
                        ForEach(notes.sets) { set in
                            Label { Text(verbatim: set.name) } icon: { Image(systemName: "folder") }
                                .tag(Optional(set.id))
                        }
                    }
                    .pickerStyle(.inline)
                    Divider()
                    Button("New Set", systemImage: "folder.badge.plus") { naming = true }
                } label: {
                    HStack(spacing: 4) {
                        Text("Set").foregroundStyle(Color(.label))
                        Spacer()
                        setNamed
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                    }
                    .foregroundStyle(Color(.secondaryLabel))
                }
            }
            Section {
                TextField("Title", text: $title)
                    .font(.title2.bold())
                    .focused($isTitle)
                    .accessibilityLabel("Title")
                TextField("Write here", text: $written, axis: .vertical)
                    .accessibilityLabel("Note")
            } footer: {
                if let note, !library.ownPrograms(reading: note).isEmpty {
                    Text("Your changes show in every Program this Note is in.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(20)
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(role: .confirm) {
                    id.map(kept)
                }
                .disabled(isBlank)
            }
        }
        .alert("New Set", isPresented: $naming) {
            TextField("Name this Set", text: $setName)
            Button("Cancel", role: .cancel) { setName = "" }
            Button("Save") {
                if !setName.allSatisfy(\.isWhitespace) {
                    name(setName)
                }
                setName = ""
            }
        }
        .onAppear(perform: read)
        .onChange(of: title) { save() }
        .onChange(of: written) { save() }
        .onChange(of: set) { was, set in
            if was != nil, let id, let set {
                notes.move(id, toSet: set)
            }
        }
        .onDisappear(perform: leave)
    }

    @ViewBuilder private var setNamed: some View {
        if let name = notes.sets.first(where: { $0.id == set })?.name {
            Text(verbatim: name)
        } else {
            unmadeSet
        }
    }

    private var unmadeSet: Text {
        newSet.map { Text(verbatim: $0) } ?? Text("My Notes")
    }

    /// Once: the page also appears again after another tab was open over it.
    private func read() {
        guard !isRead else { return }
        isRead = true
        guard let note else {
            set = into ?? notes.sets.first?.id
            isTitle = true
            return
        }
        set = notes.set(holding: note)?.id
        if let text = notes.note(id: note) {
            title = text.title
            written = text.body
        }
    }

    private func name(_ name: String) {
        newSet = name
        madeSet = id == nil ? nil : notes.createSet(name: name)
        set = madeSet
    }

    private func save() {
        if let id {
            guard notes.note(id: id).map({ $0.title != title || $0.body != written }) ?? true else { return }
            notes.update(id, title: title, body: written)
        } else if !isBlank {
            if set == nil, let newSet {
                madeSet = notes.createSet(name: newSet)
                set = madeSet
            }
            made = notes.create(
                in: set,
                title: title,
                body: written,
                firstSetNamed: String(localized: "My Notes")
            )
            set = notes.set(holding: made)?.id
        }
    }

    /// Nothing empty is kept. A Set that goes with its Note is made again with the next word.
    private func leave() {
        if let made, isBlank {
            notes.delete(made)
            self.made = nil
        }
        if let madeSet, notes.notes(in: madeSet).isEmpty {
            notes.deleteSet(madeSet)
            self.madeSet = nil
            if set == madeSet {
                set = nil
            }
        }
    }
}
