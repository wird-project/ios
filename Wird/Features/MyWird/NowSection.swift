import SwiftUI
import WirdDomain

/// What can be said now: a shelf of large cards for what is open until some time of the day, and under it a wide card
/// for
/// each that is open all day or was begun.
struct NowSection: View {
    let today: Today
    let cards: Namespace.ID
    let act: (EntryAct, MyWirdEntry) -> Void

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private var isOneColumn: Bool { textSize.isAccessibilitySize }

    var body: some View {
        if !today.open.isEmpty || !today.begunOrAllDay.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                if today.hasPlace {
                    Text("Now")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 16)
                        .padding(.bottom, -2)
                }
                if !today.open.isEmpty {
                    shelf
                }
                if !today.begunOrAllDay.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(today.begunOrAllDay, content: wide)
                    }
                    .padding(.horizontal, 16)
                    .spokenHeading("Open all day")
                }
            }
        }
    }

    @ViewBuilder private var shelf: some View {
        if isOneColumn {
            VStack(spacing: 10) {
                ForEach(today.open.filter { !$0.isSaid } + today.open.filter(\.isSaid), content: large)
            }
            .padding(.horizontal, 16)
        } else {
            NowShelf(opensOn: today.firstToSay) { ForEach(today.open, content: large) }
        }
    }

    private func large(_ card: ProgramCard) -> some View {
        let until = card.window.map { TimeWords(locale).until($0) } ?? ""
        return CardButton(card: card, cards: cards, act: act) {
            LargeCard(
                program: card.program, until: .detail(until, isLarge: isOneColumn),
                holding: openings.holding(card, in: locale), share: card.share, done: openings.done(card, in: locale)
            )
        }
        .accessibilitySortPriority(card.isSaid ? 0 : 1)
    }

    private func wide(_ card: ProgramCard) -> some View {
        CardButton(card: card, cards: cards, act: act) {
            WideCard(
                program: card.program, detail: .detail(openings.line(card, in: locale), isLarge: isOneColumn),
                share: card.share, done: Text(verbatim: openings.done(card, in: locale))
            )
        }
    }
}

/// A card that opens its Program, and grows into the reading screen.
struct CardButton<Label: View>: View {
    let card: ProgramCard
    let cards: Namespace.ID
    let act: (EntryAct, MyWirdEntry) -> Void
    @ViewBuilder let label: Label

    var body: some View {
        Button { act(.open(.program), card.entry) } label: { label }
            .buttonStyle(.plain)
            .matchedTransitionSource(id: card.id, in: cards)
            .modifier(EntryMenu(
                entry: card.entry, canStartOver: card.said.isBegun && card.program.sharedPractice == nil
            ) { act($0, card.entry) })
    }
}
