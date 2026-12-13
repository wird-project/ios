import SwiftUI
import WirdDomain
import WirdStore

/// The text about to be added, whole, or the āyāt typed where they were asked for, and its count. Add puts it in the
/// Program and goes back there.
struct AddingPage: View {
    @State var practice: Practice
    var choosesAyat = false
    let add: (Practice) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(NoteStore.self) private var notes
    @Environment(\.making) private var making
    @State private var words: PracticeWords?
    @State private var ayat: AyatRow.Typed = .kept
    @State private var isNext = false

    var body: some View {
        List {
            if making != nil {
                StepHeader(
                    step: 2,
                    question: making?.isReading == true
                        ? "Choose how much each time"
                        : "Choose how many times",
                    line: stepLine
                )
            }
            if words?.didNotOpen == true {
                Section {
                    UnreadText { words = corpus.words(of: practice, notes: notes) }
                }
            } else if let words {
                Section {
                    PracticeCard(practice: practice, words: words)
                    if choosesAyat {
                        AyatRow(practice: $practice, typed: $ayat, startsEmpty: making?.isReading != true)
                    }
                    if choosesAyat || making?.isReading == false {
                        ShowTheText(practice: practice, words: words)
                            .disabled(ayat != .kept)
                    }
                } footer: {
                    if case let .past(surah) = ayat {
                        PastTheSurah(surah: surah)
                    }
                }
                if making?.isReading == true {
                    WholeOrShare(practice: $practice)
                }
                if practice.share == nil {
                    CountSection(practice: $practice)
                } else {
                    ShareSection(practice: $practice)
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(20)
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
        .tint(.accentColor)
        .background(TapsEndTyping())
        .toolbar {
            if making == nil {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", role: .confirm) { add(practice) }
                        .disabled(ayat != .kept || words?.didNotOpen != false)
                }
            }
        }
        .navigationTitle(making?.title ?? "")
        .modifier(StepButton(
            title: "Next",
            isShown: making != nil,
            isEnabled: ayat == .kept && words?.didNotOpen == false && !isOneAyahInShares
        ) {
            isNext = true
        })
        .navigationDestination(isPresented: $isNext) {
            if let words, let making {
                LastStep(practice, words: words, making: making).toolbarVisibility(.hidden, for: .tabBar)
            }
        }
        .task(id: practice.selection) {
            words = corpus.words(of: practice, notes: notes)
        }
    }
}

extension AddingPage {
    private var stepLine: LocalizedStringKey? {
        guard making?.isReading == true else { return nil }
        return "All of it, or a share at a time."
    }

    /// A share needs more than one āyah to go on from.
    private var isOneAyahInShares: Bool {
        if practice.share?.isPaced == true, case .quranAyah = practice.selection {
            return true
        }
        return false
    }
}

/// «All of It | A Share at a Time» for one sūrah, or some of its āyāt.
private struct WholeOrShare: View {
    @Binding var practice: Practice

    var body: some View {
        Section {
            Picker("Read", selection: Binding { practice.share?.isPaced == true } set: { isShared in
                practice.goal = nil
                practice.share = isShared ? Share.first(of: practice.selection) : .whole
            }) {
                Text("All of It").tag(false)
                Text("A Share at a Time").tag(true)
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            .listRowBackground(Color.clear)
            .listRowInsets(.all, 0)
        }
    }
}
