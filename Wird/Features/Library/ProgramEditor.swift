import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A Program of the reader's own while it is made, copied or changed: Save keeps the draft whole, and Cancel drops it.
struct ProgramEditor: View {
    private let saved: ((ContentID) -> Void)?

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(Corpus.self) private var corpus
    @Environment(NoteStore.self) private var notes
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    @State private var opened: ProgramDraft
    @State private var draft: ProgramDraft
    @State private var words: [ContentID: PracticeWords] = [:]
    @State private var isReordering = false
    @State private var isDeleting = false
    @State private var isAdding = false

    init(_ draft: ProgramDraft, saved: ((ContentID) -> Void)? = nil) {
        _opened = State(initialValue: draft)
        _draft = State(initialValue: draft)
        self.saved = saved
    }

    var body: some View {
        List {
            PictureSection(draft: $draft)
            NameSection(draft: $draft, taken: draft.practices.isEmpty ? nil : taken.text, original: original)
            if draft.isReading, let one = draft.practices.first {
                ReadingSections(practice: $draft.practice(one), words: words[one.id] ?? .empty)
                WhenSection(draft: $draft, name: name)
            } else if draft.practices.count == 1, let one = draft.practices.first {
                OnePracticeSections(practice: $draft.practice(one), words: words[one.id] ?? .empty) { isAdding = true }
                WhenSection(draft: $draft, name: name)
            } else {
                WhenSection(draft: $draft, name: name)
                PracticesSection(draft: $draft, isEditing: $isReordering, words: words) { isAdding = true }
            }
            PlaceSection(draft: $draft, name: name)
            if draft.origin == .kept {
                Section {
                    Button("Delete Program", role: .destructive) { isDeleting = true }
                }
            }
        }
        .listStyle(.insetGrouped)
        // At the largest sizes the handle stands under the name, where Apple's would take a third of its line.
        .environment(\.editMode, .constant(isReordering && !textSize.isAccessibilitySize ? .active : .inactive))
        .scrollDismissesKeyboard(.interactively)
        .background(TapsEndTyping())
        .tint(.accentColor)
        .navigationTitle(draft.origin == .new ? "New Program" : "Edit Program")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar { bar }
        .asksBeforeLosing(draft != opened)
        .deleteProgramQuestion(name, isAsked: $isDeleting) {
            dismiss()
            library.deleteProgram(draft.id)
        }
        .navigationDestination(isPresented: $isAdding) {
            AddPractice(program: name, held: draft.practices) { practice in
                draft.practices.append(practice)
                isAdding = false
            }
            .toolbarVisibility(.hidden, for: .tabBar)
        }
        .onChange(of: draft.practices.map(\.selection), initial: true, readWords)
        .onChange(of: notes.all, readWords)
    }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CloseButton(hasChanges: draft != opened)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                .disabled(!draft.canBeSaved(since: opened))
        }
    }

    private func save() {
        guard let id = library.keep(draft, in: locale) else { return }
        reminders.askToRemind(of: id)
        if let saved {
            saved(id)
        } else {
            dismiss()
        }
    }

    private func readWords() {
        words = Dictionary(draft.practices.map { ($0.id, corpus.words(of: $0, notes: notes)) }) { first, _ in first }
    }

    /// The words it goes by while it has no name.
    private var taken: (text: String, isArabic: Bool) {
        let first = draft.practices.first
        return Program.nameTaken(from: first, saying: first.flatMap { words[$0.id] }, in: locale)
    }

    private var name: String { draft.keptName ?? taken.text }

    /// What a copy is a copy of, where it has the original's place in My Wird.
    private var original: String? {
        guard let sourceID = draft.sourceID, myWird.entries.contains(where: { $0.programID == draft.programInMyWird }),
              let original = library.programs.first(where: { $0.id == sourceID }),
              let collection = library.collection(of: original)?
                  .display(arabicUI: locale.language.languageCode == .arabic)
        else { return nil }
        return String(localized: "program.copy \(original.name(in: locale)) \(collection.text)", locale: locale)
    }
}

extension Binding<ProgramDraft> {
    /// One Practice of the draft, held by its id, so that removing it leaves no index behind.
    func practice(_ practice: Practice) -> Binding<Practice> {
        Binding<Practice> {
            wrappedValue.practices.first { $0.id == practice.id } ?? practice
        } set: {
            wrappedValue.change($0)
        }
    }
}

/// The heading over a part of Edit Program.
struct EditorHeading: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Color(.label))
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }
}

#if DEBUG
    #Preview("New") {
        NavigationStack { ProgramEditor(ProgramDraft(in: nil)) }.models(.withNotes())
    }

    #Preview("One text") {
        let practice = Practice(id: .own(UUID()), selection: .dhikr(dhikrID: 15), goal: nil, proof: [])
        NavigationStack { ProgramEditor(ProgramDraft(in: nil, holding: [practice])) }
            .models(.bundledPreview(language: .english))
    }

    #Preview("Several") {
        let practices = [15, 16, 17].map {
            Practice(id: .own(UUID()), selection: .dhikr(dhikrID: $0), goal: Goal(count: 33, open: false), proof: [])
        }
        NavigationStack { ProgramEditor(ProgramDraft(in: nil, holding: practices)) }
            .models(.bundledPreview(language: .english))
    }
#endif
