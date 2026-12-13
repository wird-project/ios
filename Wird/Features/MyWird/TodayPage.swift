import SwiftUI
import WirdDomain

/// Today from top to foot: what is at hand, what is open now, then what comes.
struct TodayPage: View {
    let today: Today
    /// Where a card grows into its reading from.
    let cards: Namespace.ID
    let add: () -> Void
    let act: (EntryAct, MyWirdEntry) -> Void

    @Environment(PlaceAndTimes.self) private var times
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    @AccessibilityFocusState private var isOnTitle: Bool

    private var isOneColumn: Bool { textSize.isAccessibilitySize }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                title
                    .padding(.bottom, today.atHand.isEmpty || isOneColumn || today.arrived != nil ? 0 : -16)
                if let arrived = today.arrived {
                    RowBox { TodayRow(row: arrived, act: act) }
                }
                if today.isEmpty {
                    EmptyWords(title: "No Programs", line: "The Programs you add appear here.") {
                        Button("Add Program", action: add)
                    }
                } else {
                    parts
                }
            }
            .padding(.bottom, 28)
        }
        .accessibilityDefaultFocus($isOnTitle, true)
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 0) {
            DateLine(day: HijriDay(day: today.day, locale: locale))
            Text("Today’s Wird")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($isOnTitle)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var parts: some View {
        if !isOneColumn {
            chips
        }
        if !today.hasPlace {
            NoPlaceWords(location: times.location)
        }
        NowSection(today: today, cards: cards, act: act)
        if isOneColumn {
            chips
        }
        ForEach(today.parts) { part in
            section {
                VStack(alignment: .leading, spacing: 4) {
                    if part.beginsDay {
                        DateLine(day: HijriDay(day: part.day, locale: locale)).accessibilityAddTraits(.isHeader)
                    }
                    heading(part.prayer.name(in: ReaderStrings(locale)))
                }
                .padding(.top, part.beginsDay ? 16 : 0)
            } rows: {
                ForEach(part.rows) { TodayRow(row: $0, act: act) }
            }
        }
        ForEach(today.later, content: otherDay)
        AddProgramButton(add: add)
            .padding(.horizontal, 16)
            .padding(.top, -8)
    }

    @ViewBuilder private var chips: some View {
        if !today.atHand.isEmpty {
            AtHandShelf {
                ForEach(today.atHand) { card in
                    CardButton(card: card, cards: cards, act: act) { ProgramChip(program: card.program) }
                }
            }
        }
    }

    private func otherDay(_ later: Today.Day) -> some View {
        let day = HijriDay(day: later.day, locale: locale)
        let isWeekly = later.rows.contains { $0.entry.program.schedule?.weekly != nil }
        return section {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                heading(isWeekly ? day.weekday : day.date)
                if isWeekly {
                    Text(verbatim: day.date)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 8)
            .accessibilityElement(children: .combine)
        } rows: {
            ForEach(later.rows) { TodayRow(row: $0, day: day, act: act) }
        }
    }

    private func section(
        @ViewBuilder heading: () -> some View, @ViewBuilder rows: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            heading().padding(.horizontal, 16)
            RowBox(rows: rows)
        }
    }

    private func heading(_ title: String) -> some View {
        Text(verbatim: title)
            .font(.title3.weight(.semibold))
            .accessibilityAddTraits(.isHeader)
    }
}

/// A Program that is to come, and when.
private struct TodayRow: View {
    let row: Today.Row
    /// The day it stands under, where that is not today.
    var day: HijriDay?
    let act: (EntryAct, MyWirdEntry) -> Void

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button { act(.open(.coming), row.entry) } label: {
            ProgramRow(program: row.entry.program, detail: detail).boxRow()
        }
        .buttonStyle(.plain)
        .modifier(EntryMenu(entry: row.entry, door: .coming) { act($0, row.entry) })
    }

    /// How far it is said, else the reader's own time, or the one Program that has a name for its time, else when it
    /// comes.
    private var detail: Text? {
        if let card = row.card {
            return .detail(openings.line(card, in: locale), isLarge: textSize.isAccessibilitySize)
        }
        if let time = row.entry.entry.time {
            return TimeWords(locale).own(time)
        }
        if row.entry.program.id == Program.waking {
            return Text("On waking")
        }
        if let day {
            return row.entry.program.rhythm(on: day)
        }
        return row.window.map { Text("Starts \($0.startAt.clock(in: locale))") }
    }
}
