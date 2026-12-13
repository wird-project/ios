import SwiftUI
import WirdDomain
import WirdStore

/// All the reader keeps, in one list: to remove from, and to put in order where the day does not. Nothing changes
/// outside it until Done.
struct EditMyWirdView: View {
    let addProgram: () -> Void

    @Environment(MyWirdStore.self) private var myWird
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    /// `nil` until something is changed here.
    @State private var changed: MyWirdDraft?
    @State private var opened: UUID?
    @AccessibilityFocusState private var focus: UUID?

    private var draft: MyWirdDraft { changed ?? MyWirdDraft(myWird.programs) }

    var body: some View {
        let wird = WholeWird(draft.entries, by: ScheduleEvaluator(), at: .now)
        NavigationStack {
            List {
                Group {
                    top
                    groups(wird)
                }
                .listSectionSeparator(.hidden)
                .listSectionMargins(.vertical, 0)
                .listRowSeparator(.hidden)
                .listRowInsets(.vertical, 8)
            }
            .listStyle(.plain)
            .headerProminence(.increased)
            // At the largest sizes the handle stands under the name, where Apple's would take a third of its line.
            .environment(\.editMode, .constant(textSize.isAccessibilitySize ? .inactive : .active))
            .environment(\.defaultMinListRowHeight, 0)
            .navigationTitle("Edit My Wird")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $opened) { id in
                if let entry = (draft.entries + myWird.programs).first(where: { $0.id == id }) {
                    TimeAndReminderView(whole: changing(entry)) {
                        opened = nil
                        remove(entry, from: wird.group(of: entry))
                    }
                }
            }
            .toolbar { bar }
        }
        .asksBeforeLosing(draft.hasChanges)
    }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            CloseButton(hasChanges: draft.hasChanges)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Done", systemImage: "checkmark", role: .confirm) {
                save()
                dismiss()
            }
            .disabled(!draft.hasChanges)
        }
    }

    // MARK: - The list

    private var top: some View {
        Section {
            if let removed = draft.removed {
                small(Text(verbatim: removed.program.removal(in: locale)))
            } else if draft.entries.contains(where: { !$0.program.isUntimed }) {
                small(Text("Tap a Program with a time to set its time and reminder."))
            }
            AddProgramButton {
                save()
                addProgram()
            }
        }
    }

    @ViewBuilder private func groups(_ wird: WholeWird) -> some View {
        if !wird.whenItHappens.isEmpty {
            Section {
                ForEach(wird.whenItHappens) { row($0, nil, in: wird.whenItHappens, isMovable: true) }
                    .onMove { move(wird.whenItHappens, from: $0, to: $1) }
            } header: {
                heading("When it happens")
            } footer: {
                small(Text("These show at the top of Today’s Wird, in this order."))
            }
        }
        if !wird.everyDay.isEmpty {
            Section {
                ForEach(wird.everyDay) { row($0, hours(of: $0), in: wird.everyDay) }
            } header: {
                heading("Every day")
            }
        }
        if !wird.onItsDay.isEmpty {
            Section {
                ForEach(wird.onItsDay, id: \.entry.id) { entry, next in
                    row(entry, day(of: entry, next: next), in: wird.onItsDay.map(\.entry))
                }
            } header: {
                heading("On its day")
            }
        }
    }

    private func heading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(.primary)
            .listRowInsets(.top, 18)
            .listRowInsets(.bottom, 6)
    }

    private func small(_ words: Text) -> some View {
        words
            .font(.footnote)
            .foregroundStyle(Color(.secondaryLabel))
    }

    private func row(
        _ entry: MyWirdEntry, _ detail: Text?, in group: [MyWirdEntry], isMovable: Bool = false
    ) -> some View {
        let move = { (places: IndexSet, place: Int) in move(group, from: places, to: place) }
        return EditMyWirdRow(
            entry: entry, detail: entry.entry.time.map(TimeWords(locale).own) ?? detail,
            place: group.firstIndex(of: entry) ?? 0, count: group.count, focus: $focus,
            open: entry.program.isUntimed ? nil : { opened = entry.id },
            remove: { remove(entry, from: group) },
            move: isMovable ? move : nil
        )
    }

    /// When it opens, unless its name says it.
    private func hours(of entry: MyWirdEntry) -> Text? {
        guard let schedule = entry.schedule, entry.program.id != Program.waking else { return nil }
        if schedule.isAllDay {
            return Text("All day")
        }
        let prayer = schedule.hours?.from.anchor.name(in: ReaderStrings(locale)) ?? ""
        return entry.program.name(in: locale).contains(prayer) ? nil : schedule.start(in: locale)
    }

    private func day(of entry: MyWirdEntry, next: Date?) -> Text? {
        guard let next else { return nil }
        let day = HijriDay(day: next, locale: locale)
        return entry.program.rhythm(on: day).map { entry.schedule?.weekly == nil ? Text(verbatim: day.date) : $0 }
    }

    // MARK: - What it changes

    private func remove(_ entry: MyWirdEntry, from group: [MyWirdEntry]) {
        var draft = draft
        let next = draft.remove(entry, from: group)
        withAnimation { changed = draft }
        entry.program.announceRemoval(in: locale)
        focus = next
    }

    private func move(_ group: [MyWirdEntry], from places: IndexSet, to place: Int) {
        var draft = draft
        draft.move(group, from: places, to: place)
        withAnimation { changed = draft }
    }

    private func changing(_ entry: MyWirdEntry) -> Binding<MyWirdEntry> {
        Binding { draft.entries.first { $0.id == entry.id } ?? entry } set: { entry in
            var draft = draft
            draft.change(entry)
            changed = draft
        }
    }

    private func save() {
        if draft.hasChanges {
            myWird.keep(draft.entries)
        }
    }
}

#if DEBUG
    #Preview("One of each kind") {
        EditMyWirdView {}.models(.withMyWird([6801, 2701, 2505, 11901]))
    }

    #Preview("Nothing kept") {
        EditMyWirdView {}.models(.preview(language: .english))
    }
#endif
