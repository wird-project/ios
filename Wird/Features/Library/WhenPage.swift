import SwiftUI
import WirdDomain

/// When a timed Program comes: its days, then its hours. A preset sets days and months only, never hours.
struct WhenPage: View {
    @Binding var schedule: Schedule
    /// «Open now, until Isha.», «Next: Friday, from Asr · in 3 days.»
    let next: String?
    /// A reading in shares keeps its own Starts Over, which is never Each Time.
    let readsInShares: Bool

    /// Decided as the page opens, and by the reader after: what Custom holds may be a preset's own days.
    @State private var isCustom: Bool
    @State private var saidNext: String?

    /// So that VoiceOver says when it comes once the days are set, and not at each touch.
    private static let settles = Duration.seconds(1)

    init(schedule: Binding<Schedule>, next: String?, readsInShares: Bool) {
        (_schedule, self.next, self.readsInShares) = (schedule, next, readsInShares)
        _isCustom = State(initialValue: !DaysPreset.allCases.contains { $0.matches(schedule.wrappedValue) })
    }

    var body: some View {
        List {
            Section {
                Menu {
                    choice(.everyDay)
                    ForEach(DaysPreset.groups, id: \.presets) { group in
                        Section(group.title) {
                            ForEach(group.presets, id: \.self, content: choice)
                        }
                    }
                    Section {
                        Toggle("Custom", isOn: Binding { shown == nil } set: { _ in
                            guard shown != nil else { return }
                            isCustom = true
                            schedule = schedule.on(week: [], days: [], months: [], keepingStart: readsInShares)
                        })
                    }
                } label: {
                    PopUpRow(title: Text("Days"), value: Text(shown?.name ?? "Custom"))
                }
                if shown == nil {
                    CustomDays(schedule: $schedule, keepsStart: readsInShares)
                }
            } footer: {
                if shown == nil || schedule.weekly?.days == [.fri] {
                    daysFooter
                }
            }
            Section {
                Toggle("hours.all-day", isOn: Binding { schedule.isAllDay } set: { isOn in
                    let from = AnchoredTime(anchor: isOn ? .maghrib : .fajr, offsetMinutes: 0)
                    let until = AnchoredTime(anchor: isOn ? .maghrib : .isha, offsetMinutes: 0)
                    schedule = schedule
                        .at(DailyWindow(from: from, until: until).fitted(keepsToItsDay: schedule.selectsDays))
                }.animation())
                if let hours = schedule.daily, !schedule.isAllDay {
                    HoursRows(
                        hours: Binding { hours } set: { schedule = schedule.at($0) },
                        keepsToItsDay: schedule.selectsDays
                    )
                }
            } footer: {
                if let next {
                    Text.detail(next, isLarge: false).foregroundStyle(Color(.label))
                        .onAppear { saidNext = next }
                        .task(id: next) {
                            guard let said = saidNext, said != next,
                                  await (try? Task.sleep(for: Self.settles)) != nil else { return }
                            saidNext = next
                            AccessibilityNotification.Announcement(next.replacing(" · ", with: ", ")).post()
                        }
                }
            }
            if !readsInShares, schedule.startsOver.count > 1 {
                Section {
                    Menu {
                        ForEach(schedule.startsOver, id: \.self) { reset in
                            Toggle(isOn: Binding { schedule.resets == reset } set: { _ in
                                schedule = schedule.resetting(reset)
                            }) { Text(reset.name) }
                        }
                    } label: {
                        PopUpRow(title: Text("Starts Over"), value: Text(schedule.resets.name))
                    }
                } footer: {
                    Text(schedule.resets.meaning)
                }
            }
        }
        .tint(.accentColor)
        .navigationTitle("When")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var daysFooter: some View {
        VStack(alignment: .leading, spacing: 8) {
            if shown == nil {
                Text("Leave one empty to include them all.")
            }
            if schedule.weekly?.days == [.fri] {
                Text("Friday begins at Maghrib on Thursday.")
            }
            if shown == nil, schedule.monthly?.hijriDays.contains(30) == true {
                Text("When a month has 29 days there is no 30th, and it does not come that month.")
            }
        }
    }

    /// The preset the Days row shows; none while the reader makes their own.
    private var shown: DaysPreset? { isCustom ? nil : preset.wrappedValue }

    private func choice(_ one: DaysPreset) -> some View {
        Toggle(isOn: Binding { shown == one } set: { _ in
            isCustom = false
            preset.wrappedValue = one
        }) { Text(one.name) }
    }

    private var preset: Binding<DaysPreset?> {
        Binding {
            DaysPreset.allCases.first { $0.matches(schedule) }
        } set: { preset in
            if let preset {
                schedule = schedule.on(preset, keepingStart: readsInShares)
            }
        }
    }
}

extension Schedule.Reset {
    var name: LocalizedStringResource {
        switch self {
        case .daily, .never: "Each Time"
        case .weekly: "Every Week"
        case .monthly: "Every Month"
        case .yearly: "Every Year"
        }
    }

    var meaning: LocalizedStringResource {
        switch self {
        case .daily, .never: "A fresh reading each time its time comes."
        case .weekly: "One reading spread over each week."
        case .monthly: "One reading spread over each month."
        case .yearly: "One reading spread over each year."
        }
    }
}
