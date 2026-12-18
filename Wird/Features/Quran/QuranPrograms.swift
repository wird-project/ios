import SwiftUI
import WirdDomain
import WirdStore

/// «Your Programs» on the Qur'an tab: each Program that reads the Qur'an, by when it is due, what is read today last,
/// in one row that slides and ends with a way to add one.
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
            VStack(alignment: .leading, spacing: 8) {
                Text("Your Programs")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 16)
                if cards.isEmpty {
                    addButton.padding(.horizontal, 16)
                } else if textSize.isAccessibilitySize {
                    // The cards' heights differ by a third at the largest text, so a row would leave gaps.
                    VStack(spacing: 10) {
                        ForEach(cards, content: card)
                        addButton
                    }
                    .padding(.horizontal, 16)
                } else {
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(cards) { card($0).frame(width: Size.cardInRow) }
                            addButton.frame(width: Size.cardInRow)
                        }
                        .scrollTargetLayout()
                    }
                    .contentMargins(.horizontal, 16, for: .scrollContent)
                    .scrollTargetBehavior(.viewAligned)
                    .scrollIndicators(.hidden)
                }
            }
        }
    }

    private var addButton: some View {
        AddProgramButton(title: "Add a Qur’an Reading", add: add)
    }

    private func card(_ quranCard: QuranCard) -> some View {
        let card = quranCard.card
        let menu = QuranCardMenu(entry: card.entry, ask: ask, programPage: programPage, edit: edit)
        return Button { open(card.entry) } label: {
            WideCard(
                program: card.program,
                detail: .detail(openings.detail(of: quranCard, in: locale), isLarge: textSize.isAccessibilitySize),
                share: card.share,
                done: Text(verbatim: openings.done(card, in: locale))
            )
        }
        .buttonStyle(.plain)
        .contextMenu { menu }
        .accessibilityActions { menu }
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
