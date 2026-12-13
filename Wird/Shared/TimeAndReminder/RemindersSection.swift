import SwiftUI
import WirdDomain

/// The first and the second reminder, each some minutes from a prayer.
struct RemindersSection: View {
    @Binding var reminder: Reminder
    let schedule: Schedule
    /// The day it next comes.
    let next: HijriDay
    let canArrive: Bool

    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale

    private var words: TimeWords { TimeWords(locale) }

    var body: some View {
        Section {
            if let hours = schedule.hours {
                toggle("First", spoken: "First reminder", isOn(\.first, from: 0))
                minutes(\.first, in: Reminder.firstRange) { words.first($0, of: hours) }
                toggle("Second", spoken: "Second reminder", isOn(\.second, from: -30))
                minutes(\.second, in: Reminder.secondRange) { words.second($0, of: hours) }
            }
        } header: {
            Text.timeHeading("Reminder")
        } footer: {
            Text(verbatim: words.arrives(reminder, at: schedule, next: next, canArrive: canArrive))
        }
    }

    private func toggle(_ title: LocalizedStringKey, spoken: LocalizedStringKey, _ isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn.animation()).accessibilityLabel(spoken)
    }

    private func isOn(_ minutes: WritableKeyPath<Reminder, Int?>, from start: Int) -> Binding<Bool> {
        Binding { reminder[keyPath: minutes] != nil } set: { isOn in
            reminder[keyPath: minutes] = isOn ? start : nil
            if isOn {
                Task { await reminders.permission.askOnce() }
            }
        }
    }

    @ViewBuilder private func minutes(
        _ minutes: WritableKeyPath<Reminder, Int?>, in range: ClosedRange<Int>, says: (Int) -> String
    ) -> some View {
        if let set = reminder[keyPath: minutes] {
            MinutesRow(
                value: says(set), range: range,
                minutes: Binding { set } set: { reminder[keyPath: minutes] = $0 }
            )
        }
    }
}

/// «Quiet» and «Not If Already Read».
struct HowItArrivesSection: View {
    @Binding var reminder: Reminder

    var body: some View {
        Section {
            Toggle(isOn: $reminder.isQuiet) {
                Text("Quiet")
                Text("Arrives without lighting the screen").foregroundStyle(Color(.secondaryLabel))
            }
            Toggle(isOn: $reminder.skipsIfRead) {
                Text("Not If Already Read")
                Text("If you have already read it, no reminder comes.").foregroundStyle(Color(.secondaryLabel))
            }
        }
    }
}
