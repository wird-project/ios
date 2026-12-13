import SwiftUI
import WirdDomain

/// From and Until, each a prayer and minutes before or after it, opening in place: the When page's hours, and an
/// entry's own time inside its day.
struct HoursRows: View {
    @Binding var hours: DailyWindow
    /// Whether the hours stay inside a day the Program chose, which ends at Maghrib.
    let keepsToItsDay: Bool

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var opened: KeyPath<DailyWindow, AnchoredTime>?

    private var words: TimeWords { TimeWords(locale, isLarge: textSize.isAccessibilitySize) }

    var body: some View {
        end(words.strings.string("From"), \.from)
        end(words.strings.string("Until"), \.until)
    }

    /// One end of the reader's hours, which opens in place.
    @ViewBuilder private func end(_ title: String, _ end: KeyPath<DailyWindow, AnchoredTime>) -> some View {
        let isOpen = opened == end
        let time = hours[keyPath: end]
        Button {
            withAnimation { opened = isOpen ? nil : end }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                    Text(verbatim: words.value(time))
                        .font(.subheadline)
                        .foregroundStyle(.tint)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(isOpen ? AnyShapeStyle(.tint) : AnyShapeStyle(Color(.secondaryLabel)))
                    .rotationEffect(.degrees(isOpen ? -180 : 0))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] + (isOpen ? 16 : 0) }
        .accessibilityRepresentation {
            Expandable(words: "\(title), \(words.value(time))", isOpen: isOpen) {
                opened = isOpen ? nil : end
            }
        }
        if isOpen {
            Group { choices(of: end, from: time) }
                .listRowInsets(.leading, 36)
        }
    }

    /// The prayer it goes from, and the minutes before or after it.
    @ViewBuilder private func choices(
        of end: KeyPath<DailyWindow, AnchoredTime>, from time: AnchoredTime
    ) -> some View {
        Menu {
            Picker(end == \.from ? "Starting Point" : "Ending Point", selection: prayer(end)) {
                ForEach(prayers(for: end, in: hours), id: \.self) { prayer in
                    Text(verbatim: prayer.name(in: words.strings)).tag(prayer)
                }
            }
        } label: {
            PopUpRow(
                title: Text(end == \.from ? "Starting Point" : "Ending Point"),
                value: Text(verbatim: time.anchor.name(in: words.strings))
            )
        }
        MinutesRow(
            value: words.offset(time.offsetMinutes), range: minutes(for: end, in: hours),
            minutes: Binding { time.offsetMinutes } set: {
                hours = fitting(hours.with(end, AnchoredTime(anchor: time.anchor, offsetMinutes: $0)))
            }
        )
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] - 16 }
    }

    private func prayers(for end: KeyPath<DailyWindow, AnchoredTime>, in hours: DailyWindow) -> [PrayerAnchor] {
        hours.prayers(for: end, keepsToItsDay: keepsToItsDay)
    }

    private func minutes(for end: KeyPath<DailyWindow, AnchoredTime>, in hours: DailyWindow) -> ClosedRange<Int> {
        hours.minutes(for: end, keepsToItsDay: keepsToItsDay)
    }

    private func prayer(_ end: KeyPath<DailyWindow, AnchoredTime>) -> Binding<PrayerAnchor> {
        Binding { hours[keyPath: end].anchor } set: { prayer in
            hours = fitting(hours.with(end, AnchoredTime(anchor: prayer, offsetMinutes: 0)))
        }
    }

    private func fitting(_ hours: DailyWindow) -> DailyWindow {
        hours.fitted(keepsToItsDay: keepsToItsDay)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        @Previewable @State var hours = DailyWindow(
            from: AnchoredTime(anchor: .fajr, offsetMinutes: 0), until: AnchoredTime(anchor: .dhuhr, offsetMinutes: -30)
        )
        List { HoursRows(hours: $hours, keepsToItsDay: true) }
    }
#endif
