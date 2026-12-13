import SwiftUI
import WirdDomain

/// Custom: the week and the months as capsules, the days of the Hijri month as the calendar's days. Each starts blank,
/// and a part left empty takes every one.
struct CustomDays: View {
    @Binding var schedule: Schedule
    let keepsStart: Bool

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private var week: [Weekday] { Self.chosen(in: schedule).week }
    private var days: [Int] { Self.chosen(in: schedule).days }
    private var months: [HijriMonth] { Self.chosen(in: schedule).months }

    var body: some View {
        if textSize.isAccessibilitySize {
            checklist("Days of the Week", value: weekWords, Self.sundayFirst, name: weekdayName, in: \.week)
            checklist("Days of the Hijri Month", value: daysWords, Array(1 ... 30), name: ordinal, in: \.days)
            checklist("Months", value: monthsWords, HijriMonth.allCases, name: monthName, in: \.months)
        } else {
            capsulesAndGrid
        }
    }

    /// At the largest sizes each part is a row with its value under the title, pushing its checklist.
    private func checklist<T: Hashable>(
        _ title: LocalizedStringKey, value: String, _ all: [T], name: @escaping (T) -> String,
        in part: WritableKeyPath<Chosen, [T]>
    ) -> some View {
        NavigationLink {
            Checklist(
                schedule: $schedule, all: all, name: name, chosen: { Self.chosen(in: $0)[keyPath: part] },
                toggle: { toggle($0, in: part) }
            )
            .navigationTitle(title)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(verbatim: value).foregroundStyle(Color(.secondaryLabel))
            }
        }
    }

    @ViewBuilder private var capsulesAndGrid: some View {
        part("Days of the Week", value: Text(weekWords)) {
            Flow {
                ForEach(Self.sundayFirst, id: \.self) { day in
                    capsule(weekdayName(day), isOn: week.contains(day)) { toggle(day, in: \.week) }
                }
            }
        }
        part("Days of the Hijri Month", value: Text(daysWords)) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 6) {
                ForEach(1 ... 30, id: \.self) { day in
                    let isOn = days.contains(day)
                    Button { toggle(day, in: \.days) } label: {
                        Text(day, format: .number.locale(locale))
                            .font(.title3.weight(isOn ? .semibold : .regular))
                            .foregroundStyle(isOn ? Color(.systemBackground) : Color(.label))
                            .frame(width: 38, height: 38)
                            .background { Circle().fill(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear)) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        part("Months", value: Text(monthsWords)) {
            Flow {
                ForEach(HijriMonth.allCases, id: \.self) { month in
                    capsule(monthName(month), isOn: months.contains(month)) { toggle(month, in: \.months) }
                }
            }
        }
    }

    private static let sundayFirst: [Weekday] = [.sun, .mon, .tue, .wed, .thu, .fri, .sat]

    private struct Chosen {
        var week: [Weekday]
        var days: [Int]
        var months: [HijriMonth]
    }

    private static func chosen(in schedule: Schedule) -> Chosen {
        Chosen(
            week: schedule.weekly?.days ?? [],
            days: schedule.monthly?.hijriDays ?? [],
            months: schedule.yearly?.hijriMonths ?? []
        )
    }

    private func toggle<T: Equatable>(_ one: T, in part: WritableKeyPath<Chosen, [T]>) {
        var chosen = Self.chosen(in: schedule)
        if let place = chosen[keyPath: part].firstIndex(of: one) {
            chosen[keyPath: part].remove(at: place)
        } else {
            chosen[keyPath: part].append(one)
        }
        schedule = schedule.on(
            week: Self.sundayFirst.filter(chosen.week.contains), days: chosen.days.sorted(),
            months: HijriMonth.allCases.filter(chosen.months.contains), keepingStart: keepsStart
        )
    }

    private func part(_ title: LocalizedStringKey, value: Text, @ViewBuilder choices: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                value.font(.subheadline).foregroundStyle(Color(.secondaryLabel))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            choices()
        }
        .padding(.vertical, 4)
    }

    private func capsule(_ name: String, isOn: Bool, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            Text(verbatim: name)
                .fontWeight(isOn ? .semibold : .regular)
                .foregroundStyle(isOn ? Color(.systemBackground) : Color(.label))
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Capsule().fill(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.tertiarySystemFill))))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var words: DayWords { DayWords(locale: locale) }
    private func weekdayName(_ day: Weekday) -> String {
        words.weekday(day)
    }

    private func monthName(_ month: HijriMonth) -> String {
        words.month(month)
    }

    private func ordinal(_ day: Int) -> String {
        words.ordinal(day)
    }

    private var weekWords: String { words.week(week) }
    private var daysWords: String { words.days(days) }
    private var monthsWords: String { words.months(months) }
}

/// One part of Custom as a list with a checkmark beside each one chosen.
private struct Checklist<Item: Hashable>: View {
    @Binding var schedule: Schedule
    let all: [Item]
    let name: (Item) -> String
    let chosen: (Schedule) -> [Item]
    let toggle: (Item) -> Void

    var body: some View {
        List(all, id: \.self) { item in
            let isOn = chosen(schedule).contains(item)
            Button { toggle(item) } label: {
                HStack {
                    Text(verbatim: name(item)).foregroundStyle(Color(.label))
                    Spacer()
                    if isOn {
                        Image(systemName: "checkmark").foregroundStyle(.tint)
                    }
                }
            }
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
        .tint(.accentColor)
        .navigationBarTitleDisplayMode(.inline)
    }
}
