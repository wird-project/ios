import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

private enum ReaderSheet: Identifiable {
    case contents, search, settings, translation(Int), addToProgram(Int)

    var id: String { String(describing: self) }
}

/// The Qur'an in the one reader, in the view it is read in.
struct QuranReader: View {
    let opening: MushafOpening

    @Environment(ProgramPictures.self) private var pictures
    @Environment(Corpus.self) private var corpus
    @Environment(Openings.self) private var openings
    @Environment(SittingStore.self) private var sittings
    @Environment(QuranPlaceStore.self) private var places
    @Environment(NoteStore.self) private var notes
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.colorScheme) private var phone
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorSchemeContrast) private var contrast
    @AppStorage(SettingKey.quranProgramView) private var programMode = ReadingMode.ofPrograms
    /// Read freely, the Qur'an opens on its pages every time.
    @State private var freeMode = ReadingMode.page
    @AppStorage(SettingKey.ground) private var chosenGround = ReadingGround.automatic
    @AppStorage(SettingKey.freeGround) private var freeGround = ReadingGround.plain
    @AppStorage(SettingKey.mushafArabic) private var arabic = true
    @AppStorage(SettingKey.mushafTranslation) private var translation = true

    @State private var reading: MushafReading
    @State private var sheet: ReaderSheet?
    @State private var path: [LibraryPlace] = []
    /// The next share of another Program, opened from the end.
    @State private var next: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?
    @State private var notice: Notice?
    @State private var boxHeight: CGFloat = 0
    /// The places as they are kept by now: only a change made here is written.
    @State private var kept = Places()

    private struct Places: Hashable {
        var markedTo: Int?
        var free: RecentPlace?
    }

    init(_ opening: MushafOpening) {
        self.opening = opening
        _reading = State(initialValue: opening.reading)
    }

    private var share: ShareReading? { opening.share }
    private var mode: Binding<ReadingMode> { share == nil ? $freeMode : $programMode }
    private var isPage: Bool { mode.wrappedValue == .page }
    private var place: MushafPlace { corpus.place(of: reading.place) ?? opening.place }

    /// A share stands on its Program's picture; the Qur'an read freely has none.
    private var picture: ProgramPicture? { share.map { pictures.picture(of: $0.opening.program) } }

    private var grounds: [ReadingGround] { share == nil ? ReadingGround.ofTheMushaf : ReadingGround.ofTheQuran }

    /// A picture chosen in a Program is the share's own in a share, and none read freely.
    private var ground: ReadingGround { chosenGround.among(grounds, else: share == nil ? freeGround : .automatic) }

    private var backdrop: Backdrop {
        Backdrop(picture: ground.picture(for: picture), colour: ground.colour(in: phone, contrast))
    }

    var body: some View {
        let (backdrop, place) = (backdrop, place)
        let title = title(at: place)
        NavigationStack(path: $path) {
            view(title)
                .overlay(alignment: .bottomLeading) {
                    if !isPage, !reading.isEnded {
                        wayBack.padding(.leading, 16).padding(.bottom, 4)
                    }
                }
                .endBox(
                    reading.isEnded, height: $boxHeight, on: isPage ? .bar : .screen, ground: backdrop
                ) { end(on: backdrop) }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if isPage {
                        ReaderFoot { wayBack } menu: { menuItems }
                    }
                }
                .notice($notice, above: isPage ? 60 : reading.isEnded ? boxHeight : 0)
                .textColours(on: backdrop.colour)
                .background { backdrop }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { bar(title, on: backdrop.colour) }
                .toolbarColorScheme(backdrop.isDark ? .dark : nil, for: .navigationBar)
                .environment(\.colorScheme, backdrop.isDark ? .dark : phone)
                .libraryPages { path.append($0) }
        }
        .sheet(item: $sheet, content: show)
        .fullScreenCover(item: $next) { QuranReader($0) }
        .newPeriodQuestion($newPeriod, opens: $next)
        .accessibilityAction(.escape) { dismiss() }
        .keepsAwake()
        .onAppear { share.map(openings.opened) }
        .task(id: Places(markedTo: reading.markedTo, free: reading.free.place)) {
            // A moment after the last move, so that pages turned quickly are written once.
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled {
                keep()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                keep()
            }
        }
        .onChange(of: sittings.revision) { follow() }
        .onDisappear(perform: keep)
    }

    // MARK: - The view

    /// How high the end box stands over the screen's edge in Lines and Scroll, while it does.
    private var box: CGFloat? { reading.isEnded ? boxHeight + EndBoxFoot.screen.room : nil }

    @ViewBuilder private func view(_ title: ReaderTitle) -> some View {
        let spoken = "\(title.spokenName), \(title.detail)"
        switch mode.wrappedValue {
        case .page:
            MushafView(reading: $reading, page: place.page, share: share, title: spoken, act: act)
        case .scroll:
            QuranScroll(reading: $reading, foot: box ?? 0, title: spoken, act: act)
                .readingTextSize()
        default:
            QuranLines(reading: $reading, box: box, title: spoken, act: act)
                .readingTextSize()
        }
    }

    private func title(at place: MushafPlace) -> ReaderTitle {
        ReaderTitle(
            at: place, byPages: isPage, share: share, isEnded: reading.isEnded, looked: isPage ? lookedUp : nil,
            in: locale
        )
    }

    /// The āyāt looked up, while the reader is at them.
    private var lookedUp: String? {
        guard let ayat = reading.lookedUp?.ayat, ayat.contains(reading.place) else { return nil }
        return corpus.name(of: ayat, in: locale)
    }

    // MARK: - The bar and the foot

    @ToolbarContentBuilder private func bar(_ title: ReaderTitle, on colour: GroundColour?) -> some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            if share == nil {
                Button(role: .close) { dismiss() }
            } else {
                Button("Back", systemImage: "chevron.backward") { dismiss() }
            }
        }
        ToolbarItem(placement: .principal) { ReaderTitleView(title: title).textColours(on: colour) }
        if !isPage {
            ToolbarItem(placement: .topBarTrailing) {
                Menu("More", systemImage: "ellipsis") { menuItems }
                    .menuOrder(.fixed)
            }
        }
    }

    private var menuItems: some View {
        QuranMenuItems(
            share: share, contents: { sheet = .contents }, search: { sheet = .search }, settings: { sheet = .settings }
        )
    }

    @ViewBuilder private var wayBack: some View {
        if let page = reading.leftAt.flatMap(corpus.place(of:))?.page {
            WayBack(page: page) { reading.goBack() }
        }
    }

    @ViewBuilder private func end(on backdrop: Backdrop) -> some View {
        if let share {
            EndBox(
                programID: share.opening.program.id, isOnPicture: backdrop.picture != nil, isSaid: true,
                unfinished: nil, open: goOn, readAgain: { reading.readAgain() }, leave: finish
            )
        }
    }

    private func finish() {
        reading.finish()
        dismiss()
    }

    /// From a share that is read to what the end offers, which comes back here.
    private func goOn(with entry: MyWirdEntry) {
        reading.finish()
        keep()
        switch openings.open(entry.program, as: entry, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(opening): next = opening
        case .words: path.append(.reading(entry.program.id, from: nil))
        case nil: break
        }
    }

    // MARK: - The sheets

    @ViewBuilder private func show(_ sheet: ReaderSheet) -> some View {
        switch sheet {
        case .contents:
            MushafContents(here: place) { jump(to: $0) }.environment(\.goesOnlyTo, reading.share?.bounds)
        case .search:
            MushafSearch(choose: jump).environment(\.goesOnlyTo, reading.share?.bounds)
        case .settings:
            ThemesSheet(
                mode: mode, ground: Binding { ground } set: { chosenGround = $0 }, choices: grounds,
                programPicture: picture
            ) {
                if !isPage {
                    TextSection(arabic: $arabic, translation: $translation)
                }
            }
        case let .translation(ayahID):
            VerseSheet(ayahID: ayahID)
        case let .addToProgram(ayahID):
            let practice = Practice(reading: ayahID)
            AddToProgram(practice: practice, words: corpus.words(of: practice, notes: notes)) {
                notice = .added(to: $0)
            }
        }
    }

    /// The place left is kept first, as the jump goes on without it.
    private func jump(to target: MushafPlace, finding typed: String? = nil) {
        if isPage, target.page == place.page {
            typed.map { reading.find(target.id, typed: $0) }
            return
        }
        keep()
        reading.jump(
            to: target.id, finding: typed, keptThere: places.recentPlace(onPage: target.page, in: corpus)
        )
    }

    // MARK: - An āyah

    private func act(_ act: AyahAct, on ayahID: Int) {
        switch act {
        case .stopHere: stop(at: ayahID)
        case .translation: sheet = .translation(ayahID)
        case .addBookmark: places.bookmark(ayahID, true)
        case .removeBookmark: places.bookmark(ayahID, false)
        case .addToProgram: sheet = .addToProgram(ayahID)
        case .copy:
            UIPasteboard.general.string = words(of: ayahID).plain(in: locale)
            notice = .copied
        case .share: words(of: ayahID).shared(in: locale).map(UIActivityViewController.share)
        case .settings: sheet = .settings
        }
    }

    /// The place moves there without a notice, and VoiceOver says where.
    private func stop(at ayahID: Int) {
        withAnimation {
            reading.stop(at: ayahID)
            notice = nil
        }
        guard let ayah = corpus.place(of: ayahID)?.ayah.ayahInSurah else { return }
        announce(String(localized: "Read up to Āyah \(Numerals.string(ayah, in: locale))"))
    }

    private func words(of ayahID: Int) -> PracticeWords {
        corpus.words(of: Practice(reading: ayahID), notes: notes)
    }

    // MARK: - What is kept

    private func keep() {
        if let share {
            guard let markedTo = reading.markedTo, markedTo != kept.markedTo else { return }
            kept.markedTo = markedTo
            openings.read(share, through: markedTo)
        } else if let place = reading.free.place, place != kept.free {
            kept.free = place
            places.keepPlace(place)
        }
    }

    /// The share was marked read elsewhere while it stands open: the place goes on from there.
    private func follow() {
        guard let share, let place = openings.place(in: share), share.ayat.contains(place), place != kept.markedTo
        else { return }
        kept.markedTo = place
        reading.follow(place)
    }
}

nonisolated extension EnvironmentValues {
    /// In a share, the āyāt that Contents and Search can go to.
    @Entry var goesOnlyTo: ClosedRange<Int>?
}

extension Practice {
    /// An āyah by itself, to copy, share or add to a Program.
    init(reading ayahID: Int) {
        self.init(id: .own(UUID()), selection: .quranAyah(ayahID: ayahID), goal: nil, proof: [])
    }
}

#if DEBUG
    #Preview("Read freely") {
        let models = AppModels.bundledPreview(language: .english)
        if let place = models.corpus.place(of: 2255) {
            QuranReader(MushafOpening(place: place)).models(models)
        }
    }

    #Preview("Looked up, in Arabic") {
        let models = AppModels.bundledPreview(language: .arabic)
        if let place = models.corpus.place(of: 2255) {
            QuranReader(MushafOpening(place: place, passage: 2255 ... 2255)).models(models)
        }
    }
#endif
