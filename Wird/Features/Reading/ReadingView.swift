import SwiftUI
import UIKit
import WirdDomain
import WirdStore
import WirdUI

private enum ReadingSheet: Identifiable {
    case contents, source, addToProgram, settings

    var id: Self { self }
}

/// One sitting of a Program, said on the screen itself.
struct ReadingView: View {
    /// Another sitting put here takes this one's place.
    @Binding private var opening: ReadingOpening

    @Environment(ProgramPictures.self) private var pictures
    @Environment(Corpus.self) private var corpus
    @Environment(NoteStore.self) private var notes
    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var phoneScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage(SettingKey.ground) private var chosenGround = ReadingGround.automatic
    @AppStorage(SettingKey.vibration) private var vibration = Vibration.medium
    @AppStorage(SettingKey.programView) private var mode = ReadingMode.ofPrograms
    @AppStorage(SettingKey.moveToNext) private var movesOn = false

    @State private var reading: ProgramReading
    @State private var read = ReadWords<ContentID>()
    @State private var boxHeight: CGFloat = 0
    @State private var sheet: ReadingSheet?
    @State private var isRestarting = false
    @State private var isChangingCount = false
    @State private var notice: Notice?
    @State private var mushaf: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?
    @State private var isLineHidden = false
    @State private var namesProgram = true

    init(opening: Binding<ReadingOpening>, start: ContentID? = nil) {
        _opening = opening
        let said = opening.wrappedValue
        _reading = State(initialValue: ProgramReading(said.sitting, over: said.practices, at: start))
    }

    private var program: Program { opening.program }
    private var practices: [Practice] { opening.practices }
    private var practice: Practice { practices[reading.current] }

    private var ground: Backdrop {
        Backdrop(
            picture: chosenGround.picture(for: pictures.picture(of: program)),
            colour: chosenGround.colour(in: phoneScheme, contrast)
        )
    }

    var body: some View {
        let ground = ground
        view
            .ignoresSafeArea(.keyboard)
            .readingTextSize()
            .endBox(
                reading.isEnded, height: $boxHeight, on: .screen, ground: ground
            ) { end(on: ground) }
            .notice($notice, above: box ?? 0)
            .textColours(on: ground.colour)
            .background { ground }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { bar(on: ground.colour) }
            .toolbarVisibility(.hidden, for: .tabBar)
            .toolbarColorScheme(ground.isDark ? .dark : nil, for: .navigationBar)
            .environment(\.colorScheme, ground.isDark ? .dark : phoneScheme)
            .modifier(RestartAlert(isPresented: $isRestarting) { record(.restart) })
            .modifier(CountAlert(
                isPresented: $isChangingCount, number: practice.counting.number,
                isComplete: opening.progress(at: reading.current).isCompleted, change: changeCount
            ))
            .sheet(item: $sheet) { show($0).environment(\.colorScheme, phoneScheme) }
            .fullScreenCover(item: $mushaf) { QuranReader($0).environment(\.colorScheme, phoneScheme) }
            .newPeriodQuestion($newPeriod, opens: $mushaf)
            .sensoryFeedback(trigger: reading.cue) { _, cue in cue.feedback(vibration) }
            .onChange(of: scenePhase) { old, _ in
                if old == .background, let renewed = openings.renewed(opening) {
                    opening = renewed
                }
            }
            .onChange(of: reading.isEnded) {
                // Contents, where the last one can be checked, says it by itself.
                if reading.isEnded, sheet == nil {
                    announceEnd()
                }
            }
            .task(id: reading.runningWait) { await goOnAfterWaiting() }
    }

    // MARK: - The view

    @ViewBuilder private var view: some View {
        switch mode {
        case .lines:
            LinesReading(
                opening: opening, reading: $reading, box: box, words: words, lineHides: { isLineHidden = $0 }, act: act
            )
        case .scroll:
            ScrollReading(
                opening: opening, reading: $reading, foot: box ?? 0, words: words, namesProgram: { namesProgram = $0 },
                act: act
            )
        case .page:
            PageReading(opening: opening, reading: $reading, box: box ?? 0, words: words, act: act) { items }
        }
    }

    private func words(_ practice: Practice) -> PracticeWords {
        read.of(practice.id, practice, in: corpus, notes: notes)
    }

    @ToolbarContentBuilder private func bar(on colour: GroundColour?) -> some ToolbarContent {
        ToolbarItem(placement: .principal) {
            ReadingTitle(
                opening: opening, current: reading.current, showsCount: isLineHidden,
                showsName: mode != .scroll || !namesProgram
            )
            .textColours(on: colour)
        }
        if mode != .page {
            ToolbarItem(placement: .topBarTrailing) {
                ReadingMenu(program: program, items: { items }, settings: { sheet = .settings })
            }
        }
    }

    @ViewBuilder private var items: some View {
        NavigationLink(value: LibraryPlace.program(program.id)) {
            Label("Go to Program", systemImage: "arrow.forward.circle")
        }
        if practices.count > 1 {
            Button("Contents", systemImage: "list.bullet") { sheet = .contents }
        }
    }

    @ViewBuilder private func show(_ sheet: ReadingSheet) -> some View {
        switch sheet {
        case .contents:
            PracticeContents(
                opening: opening, current: reading.current, words: words, check: check, choose: { reading.move(to: $0) }
            )
        case .source: SourceSheet(practice: practice, words: words(practice))
        case .addToProgram:
            AddToProgram(practice: practice, words: words(practice)) { notice = .added(to: $0) }
        case .settings: ReadingSettings(programPicture: pictures.picture(of: program))
        }
    }

    // MARK: - What the reader does

    private func act(_ act: ReadingAct, at index: Int) {
        guard act != .touch else { return touch(index) }
        // A menu opened just after a last count outlives the move to the next Practice: its acts are its own one's.
        if mode == .scroll {
            reading.attend(to: index)
        } else if index != reading.current {
            reading.move(to: index)
        }
        switch act {
        case .finish: finish()
        case .previous: reading.step(-1, among: practices.count)
        case .next: reading.step(1, among: practices.count)
        default: ask(act)
        }
    }

    /// What opens something, or only copies the words.
    private func ask(_ act: ReadingAct) {
        switch act {
        case .touch, .finish, .previous, .next: break
        case .changeCount: isChangingCount = true
        case .source: sheet = .source
        case .openInQuran: mushaf = openings.mushaf(at: practice.selection)
        case .addToProgram: sheet = .addToProgram
        case .copy:
            UIPasteboard.general.string = words(practice).plain(in: locale)
            notice = .copied
        case .settings: sheet = .settings
        case .readAgain: read = ReadWords()
        }
    }

    private func touch(_ index: Int) {
        let before = reading
        let act = mode == .scroll
            ? reading.touch(index, opening.sitting, over: practices)
            : reading.touch(opening.sitting, over: practices)
        if let act {
            record(act)
        } else if reading.current == before.current, reading.isEnded == before.isEnded {
            announceCount(of: index)
        }
    }

    private func finish() {
        guard reading.wait == nil else { return }
        let progress = opening.progress(at: reading.current)
        if let act = practice.finishing(after: progress) {
            record(act)
        } else if practice.losesCount(of: progress) {
            isRestarting = true
        } else {
            record(.restart)
        }
    }

    private func record(_ act: SittingAct) {
        let before = opening.sitting
        opening = openings.record(act, on: practice.id, in: opening)
        follow(from: before)
        if act == .restart {
            announce(String(localized: "Not yet complete"))
        } else if !practice.counting.stops, opening.sitting.isComplete(over: practices),
                  !before.isComplete(over: practices)
        {
            announce(String(localized: "All complete"))
        } else {
            announceCount(of: reading.current)
        }
    }

    private func follow(from before: Sitting) {
        reading.follow(opening.sitting, from: before, over: practices, staying: mode == .scroll && !movesOn)
    }

    private func changeCount(to count: Int) {
        guard let goal = practice.goal else { return }
        let before = opening.sitting
        opening = openings.setCount(Goal(count: count, open: goal.open), of: practice, in: opening)
        follow(from: before)
    }

    /// From Contents, which stays open: nothing moves under it.
    private func check(_ index: Int) {
        let practice = practices[index]
        let act = practice.finishing(after: opening.progress(at: index)) ?? .restart
        opening = openings.record(act, on: practice.id, in: opening)
        reading.check(practice.id, in: opening.sitting, over: practices)
        if act == .restart {
            announce(String(localized: "Not yet complete"))
        } else {
            announce(String(localized: opening.sitting.isComplete(over: practices) ? "All complete" : "Complete"))
        }
    }

    private func goOnAfterWaiting() async {
        guard let wait = reading.runningWait else { return }
        try? await Task.sleep(for: wait.length)
        if !Task.isCancelled {
            reading.goOnAfterWaiting(opening.sitting, over: practices)
        }
    }

    private func announceCount(of index: Int) {
        announce(practices[index].answer(after: opening.progress(at: index), in: locale))
    }

    // MARK: - The end

    /// How high the end box stands, while it does.
    private var box: CGFloat? { reading.isEnded ? boxHeight + EndBoxFoot.screen.room : nil }

    private func end(on ground: Backdrop) -> some View {
        EndBox(
            programID: program.id, isOnPicture: ground.picture != nil,
            isSaid: opening.sitting.isComplete(over: practices), unfinished: unfinished,
            finish: { reading.move(to: $0.index) }, open: open,
            readAgain: { openings.again(opening).map { opening = $0 } }, leave: { dismiss() }
        )
        // A touch repeated as it comes up would land on its buttons.
        .allowsHitTesting(reading.wait == nil)
    }

    /// What the end offers: words take this sitting's place, and a share of the Qurʾān opens over it.
    private func open(_ entry: MyWirdEntry) {
        switch openings.open(entry.program, as: entry, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(opening): mushaf = opening
        case .words: openings.reading(entry.program, as: entry).map { opening = $0 }
        case nil: break
        }
    }

    private var unfinished: UnfinishedPractice? {
        UnfinishedPractice(of: opening, besides: reading.current, words: words, in: locale)
    }

    private func announceEnd() {
        announce(opening.spokenEnd(
            unfinished, next: openings.openNow(besides: program.id).first?.program, in: locale
        ))
    }
}

/// The reading's own acts, opposite Back.
private struct ReadingMenu<Items: View>: View {
    let program: Program
    @ViewBuilder let items: () -> Items
    let settings: () -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(\.locale) private var locale

    var body: some View {
        Menu("More", systemImage: "ellipsis") {
            Section { items() }
            if let shared = program.shared(from: library.collection(of: program), in: locale) {
                Section {
                    ShareLink(item: shared) { Label("Share Program", systemImage: "square.and.arrow.up") }
                }
            }
            Button("Themes & Settings", systemImage: "textformat.size", action: settings)
        }
        .menuOrder(.fixed)
    }
}
