import SwiftUI
import WirdDomain
import WirdStore

/// What was said, under the day each Program's time began.
struct HistoryView: View {
    let goOn: (Sitting) -> Void
    let goTo: (ContentID) -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(SittingStore.self) private var sittings
    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    @State private var list = HistoryList()
    @AccessibilityFocusState private var focus: HistoryStop?

    /// VoiceOver takes no new focus until the question has left the screen.
    private static let questionLeaves = Duration.seconds(0.6)

    var body: some View {
        let programs = Dictionary(library.programs.map { ($0.id, $0) }) { first, _ in first }
        let today = times.day(of: .now)
        let days = list.days(of: programs, dayOf: times.day)
        List {
            ForEach(days) { day in
                Section {
                    ForEach(day.rows) { row in
                        if let program = programs[row.sitting.programID] {
                            HistoryLine(
                                row: row, program: program,
                                isToday: Calendar.gregorian.isDate(day.day, inSameDayAs: today),
                                goOn: goOn, goTo: goTo, remove: { remove(row, of: program, among: days) }
                            )
                            .accessibilityFocused($focus, equals: .row(row.id))
                        }
                    }
                } header: {
                    heading(HistoryWords(locale).heading(of: day.day, today: today), day.day)
                }
                .listRowBackground(Color(.secondarySystemBackground))
                .listRowInsets(.vertical, 8)
            }
            if let next = list.next {
                Color.clear
                    .listRowBackground(Color.clear)
                    .accessibilityHidden(true)
                    .task(id: next) { list.readMore(sittings) }
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 12, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        .overlay(alignment: .top) {
            if list.isRead, days.isEmpty, list.next == nil {
                EmptyWords(title: "No History", line: "Each Program you say is kept here, under its day.")
                    .accessibilityElement(children: .combine)
                    .accessibilityFocused($focus, equals: .empty)
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.large)
        .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
        .onAppear { list.read(sittings) }
    }

    private func heading(_ words: (title: String, dates: [String]), _ day: Date) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: words.title)
                .font(.headline)
                .foregroundStyle(Color(.label))
            dates(words.dates)
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
        }
        .listRowInsets(.horizontal, 0)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($focus, equals: .day(day))
    }

    private func dates(_ words: [String]) -> Text {
        guard words.count == 2 else { return Text(verbatim: words[0]) }
        let (first, second) = (Text(verbatim: words[0]), Text(verbatim: words[1]))
        return Text(textSize.isAccessibilitySize ? "\(first)\n\(second)" : "\(first) · \(second)")
            .accessibilityLabel(Text("\(first), \(second)"))
    }

    /// One opening of a reading in shares leaves alone, and the place stays where it is.
    private func remove(_ row: HistoryRow, of program: Program, among days: [HistoryDay]) {
        withAnimation {
            if let opening = row.opening {
                sittings.removeOpening(at: opening.openedAt, from: row.sitting.id)
            } else {
                sittings.remove(row.sitting.id)
            }
            list.read(sittings)
        }
        announce(String(localized: "\(program.name(in: locale)) removed from History", locale: locale))
        Task {
            try? await Task.sleep(for: Self.questionLeaves)
            focus = days.stop(after: row.id)
        }
    }
}

/// One sitting, or one opening of a reading in shares: what was said and when, and what can be done with it.
private struct HistoryLine: View {
    let row: HistoryRow
    let program: Program
    let isToday: Bool
    let goOn: (Sitting) -> Void
    let goTo: (ContentID) -> Void
    let remove: () -> Void

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var isAsking = false

    private var isOpen: Bool { row.opening == nil && row.sitting.isOpen(as: program) }

    var body: some View {
        Button { isOpen ? goOn(row.sitting) : goTo(program.id) } label: {
            ProgramRow(program: program, detail: .detail(said, isLarge: textSize.isAccessibilitySize))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(Color(.label))
        .contextMenu {
            if isOpen {
                Button("Continue", systemImage: "book") { goOn(row.sitting) }
            }
            goToProgram
            Button("Remove", systemImage: "trash", role: .destructive) { isAsking = true }
        }
        .accessibilityActions {
            goToProgram
            if isOpen {
                Button("Continue") { goOn(row.sitting) }
            }
        }
        .swipeActions(allowsFullSwipe: false) {
            Button("Remove", systemImage: "trash") { isAsking = true }
                .tint(.red)
        }
        .confirmationDialog("remove-from-history.question", isPresented: $isAsking, titleVisibility: .visible) {
            Button("Remove from History", role: .destructive, action: remove)
        } message: {
            if row.opening == nil, openings.isOpenAgain(without: row.sitting) {
                Text("""
                This reading of “\(program.name(in: locale))” is removed from History. Its time is still open, so \
                Today shows it as not read. This can’t be undone.
                """)
            } else {
                Text("""
                This reading of “\(program.name(in: locale))” is removed from History. The Program stays. This can’t \
                be undone.
                """)
            }
        }
    }

    private var said: String {
        let words = HistoryWords(locale)
        let read = row.opening.flatMap { opening in
            openings.part(of: opening, in: program, locale: locale).map { words.read($0, at: row.saidAt) }
        }
        return read ?? words.said(row.sitting, of: program, isToday: isToday)
    }

    private var goToProgram: some View {
        Button("Go to Program", systemImage: "arrow.forward.circle") { goTo(program.id) }
    }
}

#if DEBUG
    #Preview("Kept") {
        NavigationStack { HistoryView(goOn: { _ in }, goTo: { _ in }) }
            .models(.withMyWird([2701, 2502, 1001]) { $0.keepHistoryForUITesting() })
    }

    #Preview("Nothing kept") {
        NavigationStack { HistoryView(goOn: { _ in }, goTo: { _ in }) }
            .models(.preview(language: .english))
    }
#endif
