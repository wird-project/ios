import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// When a Program comes, whether it is in My Wird, and its time and reminder there.
struct ProgramBox: View {
    let program: Program
    let entry: MyWirdEntry?

    @Environment(MyWirdStore.self) private var myWird
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var timed: MyWirdEntry?

    private var words: TimeWords { TimeWords(locale, isLarge: textSize.isAccessibilitySize) }

    var body: some View {
        VStack(spacing: 0) {
            if let schedule = program.schedule {
                row(
                    Text(verbatim: WhenWords(context: nil, locale: locale).days(of: program)),
                    Text(verbatim: words.hours(schedule))
                )
                .accessibilityElement(children: .combine)
                Divider().padding(.horizontal, 16)
            }
            inMyWird
            if let entry, let hours = entry.schedule?.hours {
                Divider().padding(.horizontal, 16)
                timeAndReminder(entry, hours)
            }
        }
        .padding(4)
        .background(ground, in: .rect(cornerRadius: Corner.pictureBox))
        .overlay {
            if contrast == .increased {
                RoundedRectangle(cornerRadius: Corner.pictureBox).strokeBorder(.primary, lineWidth: 1)
            }
        }
        .sheet(item: $timed) { TimeAndReminderSheet(entry: $0) }
    }

    private var inMyWird: some View {
        Toggle(isOn: Binding { entry != nil } set: { isOn in
            if isOn {
                reminders.addToMyWird(program)
            } else if let entry {
                myWird.remove(entry, saidIn: locale)
            }
        }) {
            row(Text("In My Wird"), line)
        }
        .padding(.trailing, 16)
    }

    private var line: Text {
        switch (program.schedule != nil, entry != nil) {
        case (true, true): Text("Shows at its time")
        case (true, false): Text("Add it to show it at its time")
        case (false, true): Text("Kept at hand, with no time")
        case (false, false): Text("Add it to keep it at hand")
        }
    }

    private func timeAndReminder(_ entry: MyWirdEntry, _ hours: DailyWindow) -> some View {
        Button { timed = entry } label: {
            HStack {
                row(Text("Time and Reminder"), entry.entry.reminder?.first.map { reminder($0, hours) })
                Image(systemName: "chevron.forward")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.trailing, 16)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func reminder(_ minutes: Int, _ hours: DailyWindow) -> Text {
        minutes == 0 && hours.from.offsetMinutes == 0
            ? Text("When \(hours.from.anchor.name(in: words.strings)) begins")
            : Text(verbatim: words.first(minutes, of: hours))
    }

    private var ground: Color {
        reduceTransparency || contrast == .increased ? Color(.secondarySystemBackground) : .black.opacity(0.4)
    }

    private func row(_ title: Text, _ subtitle: Text?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            title.font(.body).foregroundStyle(.primary)
            subtitle?.font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .padding(.horizontal, 16)
    }
}
