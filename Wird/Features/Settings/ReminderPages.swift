import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// An entry that reminds, said from its prayer, opening its Time and Reminder.
struct ReminderRow: View {
    let entry: MyWirdEntry

    @Environment(\.locale) private var locale

    var body: some View {
        NavigationLink {
            EntryTimeAndReminder(entry: entry)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                ProgramName(program: entry.program)
                if let time = entry.remindsAt {
                    Text(verbatim: TimeWords(locale).value(time))
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
        }
        .modifier(HeardOnceBack(id: entry.id))
    }
}

/// «All Reminders», with their count, opening the page with all of them.
struct AllRemindersRow: View {
    @Environment(MyWirdStore.self) private var myWird
    @Environment(\.locale) private var locale

    var body: some View {
        let count = myWird.programs.count { $0.remindsAt != nil }
        NavigationLink {
            AllReminders()
        } label: {
            LabeledContent("All Reminders") {
                Text(verbatim: Numerals.string(count, in: locale))
            }
        }
    }
}

struct AllReminders: View {
    @Environment(MyWirdStore.self) private var myWird
    @Environment(PlaceAndTimes.self) private var times

    var body: some View {
        List {
            ForEach(myWird.programs.byReminder(on: .now, in: times.context)) { ReminderRow(entry: $0) }
                .listRowBackground(Color(.secondarySystemBackground))
        }
        .listStyle(.insetGrouped)
        .contentMargins(.top, 0, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        .navigationTitle("All Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { UndoRemoval(myWird: myWird, placement: .topBarTrailing) }
    }
}
