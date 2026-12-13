import SwiftUI
import WirdDomain

/// What a card or a row of Today asks for.
enum EntryAct {
    case open(ReadingDoor)
    case programPage
    case timeAndReminder
    case startOver
    case markAsRead(ReadingDoor)
    case remove
}

/// What a touch and hold offers, and VoiceOver as actions, which it offers from the last to the first.
struct EntryMenu: ViewModifier {
    let entry: MyWirdEntry
    var door = ReadingDoor.program
    var canStartOver = false
    let act: (EntryAct) -> Void

    func body(content: Content) -> some View {
        content
            .contextMenu {
                page
                timeAndReminder
                again
                MarkAsRead(entry: entry, door: door, act: act)
                Section { removal }
            }
            .accessibilityActions {
                removal
                MarkAsRead(entry: entry, door: door, act: act)
                again
                timeAndReminder
                page
            }
            .modifier(HeardOnceBack(id: entry.id))
    }

    private var page: some View {
        Button("Program Page", systemImage: "info.circle") { act(.programPage) }
    }

    @ViewBuilder private var timeAndReminder: some View {
        if !entry.program.isUntimed {
            Button("Time and Reminder", systemImage: "bell") { act(.timeAndReminder) }
        }
    }

    @ViewBuilder private var again: some View {
        if canStartOver {
            Button("Start Over", systemImage: "arrow.counterclockwise") { act(.startOver) }
        }
    }

    private var removal: some View {
        Button("Remove from My Wird", systemImage: "minus.circle", role: .destructive) { act(.remove) }
    }
}

/// A view of its own, so that whether there is something to mark is worked out once the menu opens, and not with the
/// card.
private struct MarkAsRead: View {
    let entry: MyWirdEntry
    let door: ReadingDoor
    let act: (EntryAct) -> Void

    @Environment(Openings.self) private var openings

    var body: some View {
        if openings.canMarkAsRead(entry.program, as: entry, from: door) {
            Button("Mark as Read", systemImage: "checkmark.circle") { act(.markAsRead(door)) }
        }
    }
}
