import SwiftUI
import WirdDomain
import WirdStore

/// The reader's own Programs, to add the text being read to one of them.
struct AddToProgram: View {
    let practice: Practice
    let words: PracticeWords
    let added: (_ programName: String) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var isMaking = false
    @State private var repeated: Program?

    var body: some View {
        NavigationStack {
            List {
                AddProgramButton(title: "New Program…") { isMaking = true }
                    .listRowSeparator(.hidden)
                    .listRowInsets(.vertical, 8)
                ForEach(library.ownCollections) { collection in
                    let programs = library.ownPrograms(in: collection.id).filter { !$0.isReading }
                    if !programs.isEmpty {
                        CollectionSection(name: collection.name, programs: programs) { program in
                            Button { choose(program) } label: {
                                ProgramRow(
                                    program: program,
                                    detail: program.detail(in: locale, isLarge: textSize.isAccessibilitySize)
                                )
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .listStyle(.plain)
            .headerProminence(.increased)
            .navigationTitle("Add to a Program")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: $isMaking) { NewProgram(add: addToNew) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert("Add Again?", isPresented: Binding { repeated != nil } set: {
                if !$0 {
                    repeated = nil
                }
            }, presenting: repeated) { program in
                Button("Don’t Add", role: .cancel) {}
                Button("Add Again") { add(to: program.id, named: program.name(in: locale)) }
                    .keyboardShortcut(.defaultAction)
            } message: { program in
                Text("“\(text)” is already in “\(program.name(in: locale))”.")
            }
        }
        .presentationBackground(Color(.systemBackground))
    }

    private var text: String { words.name(in: locale).text }

    /// A Program read in shares holds its reading and nothing else.
    private func choose(_ program: Program) {
        if program.practices.contains(where: { $0.selection == practice.selection }) {
            repeated = program
        } else {
            add(to: program.id, named: program.name(in: locale))
        }
    }

    private func add(to programID: ContentID, named name: String) {
        guard library.addPractice(to: programID, selection: practice.selection, goal: practice.goal) != nil else {
            return
        }
        dismiss()
        added(name)
    }

    private func addToNew(_ name: String, _ collection: ContentID?) {
        var draft = ProgramDraft(in: collection, holding: [practice.copied])
        (draft.name, draft.isTimed, draft.isInMyWird) = (name, false, false)
        guard library.keep(draft, in: locale) != nil else { return }
        dismiss()
        added(name)
    }
}

private struct NewProgram: View {
    let add: (_ name: String, _ collection: ContentID?) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(\.locale) private var locale
    @State private var name = ""
    @State private var chosen: ContentID?

    var body: some View {
        Form {
            Section {
                LabeledContent("Name") {
                    TextField("Name", text: $name).multilineTextAlignment(.trailing)
                }
            }
            Section {
                if library.ownCollections.isEmpty {
                    row(Text(verbatim: library.collectionName(nil, in: locale)), isChosen: true) {}
                }
                ForEach(library.ownCollections) { collection in
                    row(
                        Text(verbatim: collection.name),
                        isChosen: collection.id == (chosen ?? library.ownCollections.last?.id)
                    ) {
                        chosen = collection.id
                    }
                }
            } header: {
                Text("Collection")
            } footer: {
                Text("Times can be set later, in Edit Program.")
            }
        }
        .navigationTitle("New Program")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add", systemImage: "checkmark", role: .confirm) {
                    add(typed, chosen ?? library.ownCollections.last?.id)
                }
                .disabled(typed.isEmpty)
            }
        }
    }

    private var typed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func row(_ name: Text, isChosen: Bool, choose: @escaping () -> Void) -> some View {
        Button(action: choose) {
            HStack {
                name.foregroundStyle(.primary).frame(maxWidth: .infinity, alignment: .leading)
                if isChosen {
                    Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

#if DEBUG
    #Preview("None of the reader's own") {
        ReadingPreview { opening, models in
            let practice = opening.practices[0]
            AddToProgram(
                practice: practice,
                words: models.words(of: practice),
                added: { _ in }
            )
        }
    }
#endif
