import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A Program's own page: its picture, when it comes, whether it is in My Wird, Read, and its Practices in their order.
struct ProgramView: View {
    let id: ContentID

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(NoteStore.self) private var notes
    @Environment(Corpus.self) private var corpus
    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.goTo) private var goTo

    @State private var words: [ContentID: PracticeWords] = [:]
    @State private var range: SharedRange?
    @State private var bar = HidingBar()
    @State private var isNameShown = true
    @State private var editing: ProgramDraft?
    @State private var picturing: ProgramDraft?
    @State private var isDeleting = false
    @State private var adding: Practice?
    @State private var notice: Notice?
    @State private var mushaf: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?

    var body: some View {
        if let program = library.programs.first(where: { $0.id == id }) {
            page(program)
                .navigationDestination(item: $editing) { draft in
                    ProgramEditor(draft) { kept in
                        editing = nil
                        if kept != id {
                            goTo(.program(kept))
                        }
                    }
                }
                .sheet(item: $picturing) { draft in
                    PictureSheet(draft: draft) { picture, photo in
                        var draft = draft
                        (draft.picture, draft.photo) = (picture, photo)
                        library.keep(draft, in: locale)
                    }
                }
                .fullScreenCover(item: $mushaf) { QuranReader($0) }
                .newPeriodQuestion($newPeriod, opens: $mushaf)
                .sheet(item: $adding) { practice in
                    AddToProgram(practice: practice, words: words[practice.id] ?? .empty) { notice = .added(to: $0) }
                }
                .deleteProgramQuestion(program.name(in: locale), isAsked: $isDeleting) {
                    dismiss()
                    library.deleteProgram(id)
                }
                .onChange(of: program.practices, initial: true) { read(program) }
                .onDisappear(perform: myWird.forgetRemoved)
        } else {
            ClosedPage()
        }
    }

    private func page(_ program: Program) -> some View {
        let entry = myWird.programs.first { $0.program.id == id }
        let kept = openings.kept(of: program, in: openings.time(of: program, as: entry))
        let said = Said(kept, over: program.practices, in: nil)
        let left = range.flatMap { SharesLeft(program, of: $0, after: kept, in: corpus, locale: locale) }
        return ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    ProgramHead(program: program, collection: collectionName(of: program), isNameShown: $isNameShown)
                    ProgramBox(program: program, entry: entry)
                        .padding(EdgeInsets(top: 20, leading: 16, bottom: 0, trailing: 16))
                }
                .environment(\.colorScheme, .dark)
                ReadButton(program: program, entry: entry, said: said, share: left?.next, newPeriod: $newPeriod) {
                    openShare(program, entry)
                }
                .padding(EdgeInsets(top: 14, leading: 16, bottom: 24, trailing: 16))
                if let left {
                    readings(left, of: program, entry)
                } else if program.sharedPractice?.share != nil, range == nil {
                    WhiteSheet(title: "Readings", count: nil) {
                        UnreadText { read(program) }.padding(16)
                    }
                } else {
                    practices(program, said)
                }
            }
        }
        .onScrollGeometryChange(for: ScrollGeometry.self) { $0 } action: { old, new in
            guard new.contentOffset.y != old.contentOffset.y, new.contentInsets.top == old.contentInsets.top else {
                return
            }
            bar.scroll(to: new.contentOffset.y, top: -new.contentInsets.top)
        }
        .tint(.accentColor)
        .background { ProgramGround(program: program) }
        .navigationTitle(program.name(in: locale))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: isNameShown ? .title : nil)
        .toolbarVisibility(bar.isShown ? .visible : .hidden, for: .navigationBar)
        .animation(.default, value: bar.isShown)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar { more(program, said) }
        .notice($notice, above: 0)
    }

    @ViewBuilder private func readings(_ left: SharesLeft, of program: Program, _ entry: MyWirdEntry?) -> some View {
        if !left.shares.isEmpty {
            let count = left.shares.count.written(in: locale)
            WhiteSheet(
                title: "Readings",
                count: left.isBegun ? String(localized: "\(count) left", locale: locale) : count
            ) {
                ReadingRows(shares: left.shares, words: left.words) { share in
                    if share.startIndex == left.shares.first?.startIndex {
                        openShare(program, entry)
                    } else {
                        mushaf = openings.mushaf(at: share)
                    }
                }
            }
        }
    }

    private func practices(_ program: Program, _ said: Said) -> some View {
        let isOne = program.practices.count == 1
        let upNext = if case let .begun(_, next, _) = said {
            next - 1
        } else {
            Int?.none
        }
        return WhiteSheet(
            title: isOne ? nil : "Practices", count: isOne ? nil : program.practices.count.written(in: locale)
        ) {
            ForEach(Array(program.practices.enumerated()), id: \.element.id) { index, practice in
                PracticeRow(
                    program: id, practice: practice, words: words[practice.id] ?? .empty,
                    number: isOne ? nil : index + 1, isUpNext: index == upNext
                ) { adding = practice }
            }
        }
    }

    private func collectionName(of program: Program) -> (text: String, isArabic: Bool)? {
        if program.id.shippedID != nil {
            return library.collection(of: program)?.display(arabicUI: locale.language.languageCode == .arabic)
        }
        return library.collectionID(of: id).map { (library.collectionName($0, in: locale), false) }
    }

    private func read(_ program: Program) {
        words = Dictionary(program.practices.map { ($0.id, corpus.words(of: $0, notes: notes)) }) { first, _ in first }
        range = program.sharedPractice.flatMap { reading in
            reading.share.flatMap { corpus.sharedRange(of: reading.selection, by: $0) }
        }
    }

    private func openShare(_ program: Program, _ entry: MyWirdEntry?) {
        switch openings.open(program, as: entry, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(share): mushaf = share
        case .words, nil: break
        }
    }

    // MARK: - The menu

    @ToolbarContentBuilder private func more(_ program: Program, _ said: Said) -> some ToolbarContent {
        let isShipped = program.id.shippedID != nil
        UndoRemoval(myWird: myWird, placement: .topBarTrailing)
        if !isShipped {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit", systemImage: "pencil") { editing = library.draft(of: id) }
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                if program.isUntimed, said.isBegun {
                    Section {
                        Button("Start Over", systemImage: "arrow.counterclockwise") {
                            goTo(.reading(id, from: nil, again: true))
                        }
                    }
                }
                if let shared = program.shared(from: library.collection(of: program), in: locale) {
                    ShareLink(item: shared) { Label("Share", systemImage: "square.and.arrow.up") }
                }
                if !isShipped {
                    Button("Change Picture…", systemImage: "photo") { picturing = library.draft(of: id) }
                }
                Button("Duplicate", systemImage: "plus.square.on.square") {
                    editing = library.draft(copying: program, named: program.name(in: locale))
                }
                if !isShipped {
                    Button("Delete…", systemImage: "trash", role: .destructive) { isDeleting = true }
                        .tint(.red)
                }
            }
        }
    }
}

#if DEBUG
    #Preview("A shipped Program") {
        NavigationStack { ProgramView(id: .shipped(2701)) }.models(.bundledPreview(language: .english))
    }
#endif
