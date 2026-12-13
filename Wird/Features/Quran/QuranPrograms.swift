import SwiftUI
import WirdDomain
import WirdStore

/// «Your Programs» on the Qur'an tab: each Program that reads the Qur'an, by when it is due, what is read today last.
struct QuranPrograms: View {
    let open: (MyWirdEntry) -> Void
    /// «Mark as Read» must be asked first from where the reading goes on.
    let ask: (NewPeriodQuestion) -> Void
    let programPage: (ContentID) -> Void
    let edit: (ContentID) -> Void
    let add: () -> Void

    @Environment(Openings.self) private var openings
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let cards = openings.quranCards(at: timeline.date)
            VStack(alignment: .leading, spacing: 10) {
                if !cards.isEmpty {
                    Text("Your Programs")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(cards) { quranCard in
                    let card = quranCard.card
                    let menu = QuranCardMenu(entry: card.entry, ask: ask, programPage: programPage, edit: edit)
                    Button { open(card.entry) } label: {
                        WideCard(
                            program: card.program,
                            detail: .detail(
                                openings.detail(of: quranCard, in: locale), isLarge: textSize.isAccessibilitySize
                            ),
                            share: card.share,
                            done: Text(verbatim: openings.done(card, in: locale))
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu { menu }
                    .accessibilityActions { menu }
                }
                AddProgramButton(title: "Add a Qur’an Reading", add: add)
            }
            .padding(.horizontal, 16)
        }
    }
}

/// A card's menu. It is a view of its own, so that what it offers is worked out once it opens, and not with the card.
private struct QuranCardMenu: View {
    let entry: MyWirdEntry
    let ask: (NewPeriodQuestion) -> Void
    let programPage: (ContentID) -> Void
    let edit: (ContentID) -> Void

    @Environment(Openings.self) private var openings
    @Environment(LibraryStore.self) private var library
    @Environment(\.locale) private var locale

    var body: some View {
        Button("Open Program", systemImage: "info.circle") { programPage(entry.program.id) }
        if openings.canMarkAsRead(entry.program, as: entry) {
            Button("Mark as Read", systemImage: "checkmark.circle") {
                openings.markAsRead(entry.program, as: entry, in: locale).map(ask)
            }
        }
        if library.ownPrograms.contains(where: { $0.id == entry.program.id }) {
            Button("Edit Program", systemImage: "pencil") { edit(entry.program.id) }
        }
    }
}
