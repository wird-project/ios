import SwiftUI
import WirdDomain
import WirdStore

/// Step 3: its name, when it is said, where it is kept, and Make Program.
struct LastStep: View {
    let making: Making
    let words: PracticeWords

    @Environment(LibraryStore.self) private var library
    @Environment(\.locale) private var locale
    @State private var draft: ProgramDraft
    /// Begins as the words it goes by. Left as they are, they are not kept as a name.
    @State private var name = ""

    init(_ practice: Practice, words: PracticeWords, making: Making) {
        self.making = making
        self.words = words
        _draft = State(initialValue: ProgramDraft(
            in: making.collection, holding: [practice], isReading: making.isReading
        ))
    }

    var body: some View {
        List {
            StepHeader(
                step: 3, question: making.isReading ? "Choose when to read it" : "Choose when to say it",
                line: "At set times, or whenever you like."
            )
            if let practice = draft.practices.first {
                Section {
                    PracticeCard(practice: practice, words: words, said: said(practice))
                }
            }
            Section {
                NameFields(name: $name, summary: $draft.summary, taken: taken)
            }
            Section {
                Toggle("Comes at Set Times", isOn: $draft.isTimed)
                TimesLink(draft: $draft)
            } footer: {
                if !draft.isTimed {
                    Text(
                        draft.practices.first?.share?.isPaced != true
                            ? "Said whenever you like."
                            : "Opened whenever you like. Each opening gives the next share."
                    )
                }
            }
            PlaceSection(draft: $draft, name: name)
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(20)
        .contentMargins(.top, 8, for: .scrollContent)
        .tint(.accentColor)
        .navigationTitle(making.title)
        .navigationBarTitleDisplayMode(.inline)
        .modifier(StepButton(title: "Make Program", isEnabled: true) {
            draft.name = name == taken ? "" : name
            making.make(draft)
        })
        .scrollDismissesKeyboard(.immediately)
        .onAppear {
            if draft.collectionID == nil {
                draft.collectionID = library.ownCollections.first?.id
            }
            if name.isEmpty {
                name = taken
            }
        }
    }

    private var taken: String { Program.nameTaken(from: draft.practices.first, saying: words, in: locale).text }

    /// «Said once», «100 times», «100 times or more», «A juzʾ each time».
    private func said(_ practice: Practice) -> String {
        guard let share = practice.share, share.isPaced else {
            return practice.share == .whole
                ? String(localized: "All of It", locale: locale)
                : practice.times(in: locale) ?? String(localized: "Said once", locale: locale)
        }
        let words = locale.language.languageCode == .arabic ? share.words(in: locale) : share.amount(in: locale)
        return String(localized: "share.each \(words)", locale: locale)
    }
}

#if DEBUG
    #Preview("A reading in shares") {
        let whole = Practice(
            id: .own(UUID()), selection: .quranSurahRange(startSurahID: 1, count: 114), goal: nil,
            share: Share(amount: 1, unit: .juz), proof: []
        )
        NavigationStack {
            LastStep(whole, words: .empty, making: Making(isReading: true, collection: nil) { _ in })
        }
        .models(.bundledPreview(language: .english))
    }
#endif
