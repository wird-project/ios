import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The three kinds a Program's texts come from, the Qurʾān first, under one search that finds across them. A tap on a
/// text adds it and comes back to the Program.
struct AddPractice: View {
    let program: String
    let held: [Practice]
    let add: (Practice) -> Void

    @Environment(SearchIndex.self) private var index
    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.making) private var making
    @State private var search = ""
    @State private var adding: Practice?
    @State private var isWriting = false
    @State private var all: Kind?

    private enum Kind: Hashable { case quran, adhkar, notes }

    /// What a search finds, kind by kind; each shows its first two.
    private struct Found {
        var ayat: [QuranSearch.Hit] = []
        var adhkar: [DhikrText] = []
        var notes: [NoteText] = []

        var isEmpty: Bool { ayat.isEmpty && adhkar.isEmpty && notes.isEmpty }
    }

    var body: some View {
        let typed = search.trimmingCharacters(in: .whitespaces)
        let found = typed.isEmpty ? nil : index.texts.map { find(typed, in: $0) }
        List {
            if making != nil {
                StepHeader(
                    step: 1,
                    question: "Choose a dhikr or duʿāʾ",
                    line: "One text: a dhikr, an āyah, or your own words."
                )
            }
            if let found, found.isEmpty {
                EmptyWords(
                    title: "No Results for “\(typed)”",
                    line: """
                    Searched adhkar, the Qur’an and your Notes. Check the spelling, or try another word. You can also \
                    write your own words as a Note.
                    """
                ) {
                    Button("New Note") { isWriting = true }
                }
                .listRowBackground(Color.clear)
            } else if let found {
                results(found, typed: typed)
            } else if typed.isEmpty {
                kinds
            } else {
                ProgressView().frame(maxWidth: .infinity).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 8, for: .scrollContent)
        .modifier(Searching(isOn: all == nil, text: $search))
        .navigationTitle(making?.title ?? "Add Practice")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $all) { kind in
            switch kind {
            case .quran: QuranList(held: held, add: add, search: typed).environment(\.making, making)
            case .adhkar: AdhkarList(held: held, add: add, search: typed).environment(\.making, making)
            case .notes: NotesList(held: held, add: add, search: typed).environment(\.making, making)
            }
        }
        .navigationDestination(item: $adding) {
            AddingPage(practice: $0, add: add).environment(\.making, making)
        }
        .navigationDestination(isPresented: $isWriting) {
            NotePage(note: nil) { id in
                isWriting = false
                adding = Practice(adding: .note(noteID: id))
            }
        }
    }

    private func find(_ typed: String, in texts: SearchedTexts) -> Found {
        let query = SearchQuery(typed)
        return Found(
            ayat: texts.quran.find(typed).hits ?? [], adhkar: texts.adhkar(query), notes: notes.all.saying(query)
        )
    }

    // MARK: - What was typed

    @ViewBuilder private func results(_ found: Found, typed: String) -> some View {
        if !found.ayat.isEmpty {
            Section {
                ForEach(found.ayat.prefix(2)) { hit in
                    choice(.quranAyah(ayahID: hit.id)) { HitRow(hit: hit, typed: typed, namesSurah: true) }
                }
            } header: {
                heading("Qur’an", count: found.ayat.count, all: .quran)
            }
        }
        if !found.adhkar.isEmpty {
            Section {
                ForEach(found.adhkar.prefix(2)) { dhikr in
                    choice(.dhikr(dhikrID: dhikr.id)) { DhikrWords(dhikr: dhikr) }
                }
            } header: {
                heading("Adhkar", count: found.adhkar.count, all: .adhkar)
            }
        }
        if !found.notes.isEmpty {
            Section {
                ForEach(found.notes.prefix(2)) { note in
                    choice(.note(noteID: note.id)) { NoteWords(note: note) }
                }
            } header: {
                heading("Notes", count: found.notes.count, all: .notes)
            }
        }
    }

    private func heading(_ title: LocalizedStringKey, count: Int, all kind: Kind) -> some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(Color(.label))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if count > 2 {
                Button { all = kind } label: {
                    HStack(spacing: 4) {
                        Text("All \(Numerals.string(count, in: locale))")
                        Image(systemName: "chevron.forward")
                            .font(.subheadline.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                .font(.body)
            }
        }
        .textCase(nil)
    }

    private func choice(_ selection: Selection, @ViewBuilder words: () -> some View) -> some View {
        Button {
            adding = Practice(adding: selection)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                words().foregroundStyle(Color(.label))
                if held.contains(where: { $0.selection == selection }) {
                    InThisProgram()
                }
            }
        }
    }

    // MARK: - The three kinds

    private var kinds: some View {
        Section {
            Button { all = .quran } label: {
                kind("The Qur’an", making == nil ? "A sūrah or some āyāt" : "An āyah or a few, said as a dhikr") {
                    Image("QuranTab").renderingMode(.template).resizable().scaledToFit()
                }
            }
            Button { all = .adhkar } label: {
                kind("Adhkar", "Every dhikr, in one list") { Image(systemName: "text.quote") }
            }
            Button { all = .notes } label: {
                kind("My Notes", "Your own words, or a new Note") { Image(systemName: "square.and.pencil") }
            }
        } footer: {
            if making == nil {
                Text("Tap a text to set its count and add it to “\(program)”.")
            }
        }
    }

    private func kind(
        _ title: LocalizedStringKey, _ subtitle: LocalizedStringKey, @ViewBuilder symbol: () -> some View
    ) -> some View {
        HStack(spacing: 12) {
            KindSymbol { symbol().font(.title3) }
            VStack(alignment: .leading, spacing: 0) {
                Text(title).foregroundStyle(Color(.label))
                Text(subtitle).font(.subheadline).foregroundStyle(Color(.secondaryLabel))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.forward")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// The search goes from the bar while a list with its own is pushed: with two, iOS draws the pushed one's field without
/// its background until the push ends.
private struct Searching: ViewModifier {
    let isOn: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if isOn {
            content.searchable(
                text: $text,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Qur’an, Adhkar and Notes"
            )
        } else {
            content
        }
    }
}

#if DEBUG
    #Preview {
        NavigationStack { AddPractice(program: "Friday", held: []) { _ in } }.models(.withNotes())
    }
#endif
