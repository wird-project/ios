import SwiftUI
import WirdDomain
import WirdUI

/// A Practice of the reader's own: its text, its count, and Remove. What changes here goes into Edit Program's draft.
struct PracticeEditor: View {
    @Binding var practice: Practice
    let words: PracticeWords
    let remove: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            PracticeText(practice: $practice, words: words)
            if practice.share != nil {
                Section {
                    Picker("Read", selection: .constant(true)) {
                        Text("All of It").tag(false)
                        Text("A Share").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.large)
                    .disabled(true)
                    .listRowBackground(Color.clear)
                    .listRowInsets(.all, 0)
                } footer: {
                    Text("To read a share each time, make a separate Program.")
                }
            }
            if practice.share == nil {
                CountSection(practice: $practice)
            }
            Section {
                Button("Remove") {
                    dismiss()
                    remove()
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(20)
        .contentMargins(.top, 8, for: .scrollContent)
        .tint(.accentColor)
        .navigationTitle("Edit Practice")
        .navigationBarTitleDisplayMode(.inline)
        .background(TapsEndTyping())
    }
}

/// A Practice's text as a card, its āyāt where it is part of a sūrah, and the way to read it or change its Note.
struct PracticeText<Header: View>: View {
    @Binding var practice: Practice
    let words: PracticeWords
    @ViewBuilder var header: Header

    @State private var ayat: AyatRow.Typed = .kept

    var body: some View {
        Section {
            PracticeCard(practice: practice, words: words)
            if practice.selection.surahID != nil {
                AyatRow(practice: $practice, typed: $ayat)
            }
            if words.origin == .note {
                if case let .note(id) = practice.selection {
                    NavigationLink {
                        NoteScreen(note: id)
                    } label: {
                        Text("Edit Note")
                    }
                }
            } else {
                ShowTheText(practice: practice, words: words)
            }
        } header: {
            header
        } footer: {
            if case let .past(surah) = ayat {
                PastTheSurah(surah: surah)
            } else if words.origin == .note {
                Text("Your changes show in every Program this Note is in.")
            }
        }
    }
}

extension PracticeText where Header == EmptyView {
    init(practice: Binding<Practice>, words: PracticeWords) {
        self.init(practice: practice, words: words) { EmptyView() }
    }
}

/// The text read in the muṣḥaf where it is the Qurʾān, else on its own page.
struct ShowTheText: View {
    let practice: Practice
    let words: PracticeWords

    @Environment(Openings.self) private var openings
    @Environment(\.isEnabled) private var isEnabled
    @State private var mushaf: MushafOpening?

    var body: some View {
        if practice.selection.corpus == .quran {
            Button { mushaf = openings.mushaf(at: practice.selection) } label: {
                HStack {
                    Text("Show the Text")
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(isEnabled ? Color(.label) : Color(.tertiaryLabel))
            .fullScreenCover(item: $mushaf) { QuranReader($0) }
        } else {
            NavigationLink {
                TextPage(practice: practice, words: words)
            } label: {
                Text("Show the Text")
            }
        }
    }
}
