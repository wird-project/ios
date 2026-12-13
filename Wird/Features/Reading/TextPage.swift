import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A text to read and nothing to count: its words as the reading screen shows them, the Programs that hold it, where it
/// comes from.
struct TextPage: View {
    let practice: Practice
    @State private var words: PracticeWords
    /// What was typed in Search to find it.
    private let found: String

    @Environment(Corpus.self) private var corpus
    @Environment(LibraryStore.self) private var library
    @Environment(NoteStore.self) private var notes
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @ShownLinesSetting private var shown

    @State private var isAdding = false
    @State private var notice: Notice?
    /// The Programs it is said in.
    @State private var programs: [Program] = []

    init(practice: Practice, words: PracticeWords, found: String = "") {
        self.practice = practice
        self.found = found
        _words = State(initialValue: words)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if words.didNotOpen {
                    UnreadText { words = corpus.words(of: practice, notes: notes) }
                } else {
                    text
                }
                holders
                SourceList(practice: practice, words: words, isTitled: true)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .toolbar { menu }
        .notice($notice, above: 0)
        .sheet(isPresented: $isAdding) {
            AddToProgram(practice: practice, words: words) { notice = .added(to: $0) }
        }
        .onChange(of: library.programs, initial: true) { _, all in
            programs = all.filter { $0.practices.contains { $0.selection == practice.selection } }
        }
    }

    private var text: some View {
        let lines = shown.of(words)
        let main = lines.main ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(lines.lines.indices, id: \.self) { index in
                PracticeLine(
                    line: lines.lines[index], isQuran: words.origin == .quran, size: index < main ? .second : .largest,
                    found: found
                )
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// The Programs it is said in: one as a row, several under a heading.
    @ViewBuilder private var holders: some View {
        if !programs.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                if programs.count > 1 {
                    Text("Programs").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                }
                ForEach(programs) { program in
                    NavigationLink {
                        LibraryPage(place: .reading(
                            program.id, from: program.practices.first { $0.selection == practice.selection }?.id
                        ))
                    } label: {
                        HStack {
                            ProgramRow(
                                program: program,
                                detail: program.detail(in: locale, isLarge: textSize.isAccessibilitySize)
                            )
                            Spacer()
                            Image(systemName: "chevron.forward")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 8)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var menu: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button("Add to a Program…", systemImage: "text.badge.plus") { isAdding = true }
                Section {
                    Button("Copy", systemImage: "document.on.document") {
                        UIPasteboard.general.string = words.plain(in: locale)
                        notice = .copied
                    }
                    if let shared = words.shared(in: locale) {
                        ShareLink(item: shared) { Label("Share", systemImage: "square.and.arrow.up") }
                    }
                }
            } label: {
                Label("More", systemImage: "ellipsis")
            }
        }
    }
}

#if DEBUG
    #Preview {
        ReadingPreview { opening, models in
            let practice = opening.practices[0]
            NavigationStack {
                TextPage(
                    practice: practice,
                    words: models.words(of: practice)
                )
            }
        }
    }
#endif
