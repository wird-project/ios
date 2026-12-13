import SwiftUI
import WirdDomain

/// One entry's own page: the hours the reader gives it inside its day, and when it reminds.
struct TimeAndReminderView: View {
    @Binding var whole: MyWirdEntry
    var programPage: (() -> Void)?
    let remove: () -> Void

    @Environment(PlaceAndTimes.self) private var times
    @Environment(Reminders.self) private var reminders
    @Environment(\.locale) private var locale
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize

    private var program: Program { whole.program }
    private var words: TimeWords { TimeWords(locale, isLarge: textSize.isAccessibilitySize) }
    private var isAllowed: Bool { reminders.permission.state != .denied }

    var body: some View {
        let later = ScheduleEvaluator().unplacedRound(at: .now, among: [whole], in: .autoupdatingCurrent).later
        let next = HijriDay(day: later.first?.day ?? .now, locale: locale)
        List {
            Group {
                Section {
                    ProgramRow(program: program, detail: words.comes(program, next: next))
                        .listRowBackground(Color.clear)
                        .listRowInsets(.vertical, 8)
                }
                .listSectionMargins(.vertical, 0)
                waysOut
                if let schedule = whole.schedule {
                    RemindersSection(
                        reminder: reminder, schedule: schedule, next: next,
                        canArrive: times.context != nil && isAllowed
                    )
                }
                if reminder.wrappedValue.first != nil || reminder.wrappedValue.second != nil {
                    HowItArrivesSection(reminder: reminder)
                    YourWordsSection(words: reminder.words)
                }
                OwnTimeSection(entry: $whole.entry, program: program, next: next)
                programLink
                Section {
                    Button("Remove from My Wird", role: .destructive, action: remove)
                }
            }
            .listRowBackground(Color(.secondarySystemBackground))
        }
        .tint(.accentColor)
        .listStyle(.insetGrouped)
        .contentMargins(.top, 0, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Time and Reminder")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// One with nothing set is none, so switching on and off again changes nothing.
    private var reminder: Binding<Reminder> {
        Binding {
            whole.entry.reminder ?? Reminder()
        } set: {
            whole.entry.reminder = $0 == Reminder() ? nil : $0
        }
    }

    @ViewBuilder private var programLink: some View {
        if let programPage {
            Section {
                Button(action: programPage) {
                    HStack {
                        Text("Program Page")
                        Spacer()
                        Image(systemName: "chevron.forward")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .foregroundStyle(Color(.label))
            }
        }
    }

    // MARK: - What keeps it from arriving

    @ViewBuilder private var waysOut: some View {
        if times.location.authorization != .authorized {
            let prayer = (whole.entry.time ?? program.schedule?.hours)?.from.anchor.name(in: words.strings) ?? ""
            wayOut(
                times.location.wayOut,
                under: "\(prayer)’s time depends on where you are. Turn on location to be reminded."
            ) {
                times.location.turnOn(openURL)
            }
        }
        if !isAllowed {
            wayOut(
                "Open iPhone Settings",
                under: "Notifications for Wird are off in iPhone Settings, so no reminder can sound."
            ) {
                URL(string: UIApplication.openNotificationSettingsURLString).map { openURL($0) }
            }
        }
    }

    private func wayOut(
        _ title: LocalizedStringKey, under line: LocalizedStringKey, act: @escaping () -> Void
    ) -> some View {
        Section {
            Button(title, action: act)
        } footer: {
            Text(line)
        }
    }
}

extension Text {
    /// The small heading over one of this page's boxes.
    static func timeHeading(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(.secondaryLabel))
    }
}

#if DEBUG
    #Preview("Its own time, reminded", traits: .english) {
        @Previewable @State var whole = MyWirdEntry(
            entry: Entry(
                programID: Program.timedSample.id, position: 0, time: Program.timedSample.schedule?.hours,
                reminder: Reminder(first: -10)
            ),
            program: .timedSample
        )
        NavigationStack { TimeAndReminderView(whole: $whole) {} }
    }
#endif
