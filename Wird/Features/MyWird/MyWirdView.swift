import SwiftUI
import WirdDomain
import WirdStore

/// The first tab: Today, and what is opened, added and changed from it.
struct MyWirdView: View {
    /// The touched reminder it comes forward for, once nothing stands over it any more.
    var arrival: ReminderArrival?

    @Environment(LibraryStore.self) private var library
    @Environment(MyWirdStore.self) private var myWird
    @Environment(Openings.self) private var openings
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale

    @Namespace private var cards
    @State private var path = NavigationPath()
    @State private var sheet: Sheet?
    @State private var mushaf: MushafOpening?
    @State private var newPeriod: NewPeriodQuestion?

    private enum Place: Hashable {
        case reading(UUID, ContentID, again: Bool)
        /// Read before its time comes.
        case ahead(UUID, ContentID)
        case newProgram
        case history
        case goneOnWith(ContentID, entry: UUID?)
    }

    private enum Sheet: Identifiable {
        case edit, add, settings, time(MyWirdEntry)

        var id: String {
            switch self {
            case .edit: "edit"
            case .add: "add"
            case .settings: "settings"
            case let .time(entry): entry.id.uuidString
            }
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            TimelineView(.everyMinute) { timeline in
                TodayPage(
                    today: openings.today(at: timeline.date, arriving: reminders.arriving), cards: cards,
                    add: { sheet = .add }, act: act
                )
            }
            .navigationTitle("Today’s Wird")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
            .toolbar { bar }
            .navigationDestination(for: Place.self, destination: screen)
            .libraryPages { path.append($0) }
            .onDisappear(perform: myWird.forgetRemoved)
            .sheet(item: $sheet, content: show)
            .fullScreenCover(item: $mushaf) { QuranReader($0) }
            .newPeriodQuestion($newPeriod, opens: $mushaf)
            .onChange(of: arrival, initial: true) { arrival.map(arrive) }
        }
    }

    @ViewBuilder private func show(_ sheet: Sheet) -> some View {
        switch sheet {
        case .edit:
            EditMyWirdView { self.sheet = .add }
        case .add:
            AddProgramView {
                self.sheet = nil
                path.append(Place.newProgram)
            }
        case .settings:
            SettingsView()
        case let .time(entry):
            TimeAndReminderSheet(entry: entry) { act(.programPage, entry) }
        }
    }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        if !myWird.programs.isEmpty {
            ToolbarItem(placement: .topBarLeading) {
                Button("Edit") { sheet = .edit }
            }
            ToolbarSpacer(.fixed, placement: .topBarLeading)
        }
        UndoRemoval(myWird: myWird, placement: .topBarLeading)
        ToolbarItem(placement: .topBarTrailing) {
            Button("Settings", systemImage: "gearshape") { sheet = .settings }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("History", systemImage: "clock") { path.append(Place.history) }
        }
    }

    @ViewBuilder private func screen(_ place: Place) -> some View {
        switch place {
        case let .reading(id, programID, again):
            said(programID) { ReadingScreen(program: $0, entry: entry(id), again: again) }
                .navigationTransition(.zoom(sourceID: id, in: cards))
        case let .ahead(id, programID):
            said(programID) { ReadingScreen(program: $0, entry: entry(id), door: .coming) }
        case .newProgram:
            NewProgramPage(collection: nil) { program in
                path.removeLast()
                path.append(LibraryPlace.program(program))
            }
        case .history:
            HistoryView(
                goOn: { path.append(Place.goneOnWith($0.programID, entry: $0.entryID)) },
                goTo: { path.append(LibraryPlace.program($0)) }
            )
        case let .goneOnWith(programID, entryID):
            said(programID) { ReadingScreen(program: $0, entry: entryID.flatMap(entry)) }
        }
    }

    /// A reading stays open when its Program leaves My Wird, and closes when it is deleted.
    @ViewBuilder private func said(
        _ programID: ContentID, _ screen: (Program) -> ReadingScreen
    ) -> some View {
        if let program = library.programs.first(where: { $0.id == programID }) {
            screen(program)
        } else {
            ClosedPage()
        }
    }

    private func entry(_ id: UUID) -> MyWirdEntry? {
        myWird.programs.first { $0.id == id }
    }

    // MARK: - Acts

    private func act(_ act: EntryAct, _ entry: MyWirdEntry) {
        switch act {
        case let .open(door): open(entry, from: door)
        case .programPage: path.append(LibraryPlace.program(entry.program.id))
        case .timeAndReminder: sheet = .time(entry)
        case .startOver: path.append(Place.reading(entry.id, entry.program.id, again: true))
        case let .markAsRead(door):
            newPeriod = openings.markAsRead(entry.program, as: entry, from: door, in: locale)
        case .remove: myWird.remove(entry, saidIn: locale)
        }
    }

    /// One emptied of its Practices has nothing to say, and opens its page.
    private func open(_ entry: MyWirdEntry, from door: ReadingDoor) {
        guard !entry.program.practices.isEmpty else { return act(.programPage, entry) }
        switch openings.open(entry.program, as: entry, from: door, in: locale) {
        case let .question(question): newPeriod = question
        case let .mushaf(opening): mushaf = opening
        case .words:
            let program = entry.program.id
            path.append(
                door == .coming ? Place.ahead(entry.id, program) : Place.reading(entry.id, program, again: false)
            )
        case nil: break
        }
    }

    /// Comes forward for a reminder, and asks what «Mark as Read» on it must know first.
    private func arrive(_ reminder: ReminderArrival) {
        path = NavigationPath()
        guard reminder.marks, let entry = entry(reminder.entryID) else { return }
        newPeriod = openings.markAsRead(reminderOf: entry, openingAt: reminder.windowStart, in: locale)
    }
}

#if DEBUG
    #Preview("No Programs") {
        MyWirdView().models(.preview(language: .english))
    }

    #Preview("No place") {
        MyWirdView().models(.withMyWird(at: nil))
    }

    #Preview("Each kind") {
        MyWirdView().models(.withMyWird { $0.sayForUITesting(programIDs: [2701], practices: 1) })
    }
#endif
