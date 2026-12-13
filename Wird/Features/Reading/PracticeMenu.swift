import SwiftUI
import WirdDomain

/// What the first place of the menu does to a Practice, and what VoiceOver offers on its counter.
enum Finishing {
    case complete, restart, unmark

    init(_ practice: Practice, after progress: PracticeProgress) {
        if !progress.isCompleted {
            self = .complete
        } else {
            self = practice.losesCount(of: progress) ? .restart : .unmark
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .complete: LocalizedStringResource("reading.complete", defaultValue: "Complete")
        case .restart: "Restart"
        case .unmark: "Unmark"
        }
    }

    var symbol: String {
        switch self {
        case .complete: "checkmark.circle"
        case .restart: "arrow.counterclockwise"
        case .unmark: "xmark.circle"
        }
    }
}

/// What the reader does to a Practice being said, by a touch or from its menu.
enum ReadingAct {
    case touch, finish, previous, next, changeCount, source, openInQuran, addToProgram, copy, settings, readAgain
}

/// The ⋯ beside the count.
struct PracticeMenu: View {
    let finishing: Finishing
    let hasPrevious: Bool
    let canChangeCount: Bool
    let words: PracticeWords
    let act: (ReadingAct) -> Void
    /// Page turns its Practices sideways.
    var isSideways = false

    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var width: CGFloat = 34

    var body: some View {
        Menu {
            if textSize.isAccessibilitySize {
                moves
            } else {
                ControlGroup { moves }
            }
            Section {
                about
                shared
            }
            settings
        } label: {
            PracticeMenuLabel()
                .padding(reach)
                .contentShape(.circle)
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
        .foregroundColor(nil)
        .padding(-reach)
        .accessibilityLabel("More")
    }

    /// What the touch area has around the circle, to be 44 wide.
    private var reach: CGFloat { max(0, (44 - width) / 2) }

    var settings: some View {
        button("Themes & Settings", "textformat.size", .settings)
    }

    /// What a touch and hold on a Practice's words opens.
    @ViewBuilder var held: some View {
        Section { button(finishing.title, finishing.symbol, .finish) }
        Section { about }
        Section { shared }
    }

    @ViewBuilder var about: some View {
        if canChangeCount {
            button("Change Count…", "plusminus", .changeCount)
        }
        if words.origin != .note {
            button("Source", "book", .source)
        }
        if words.origin == .quran {
            Button { act(.openInQuran) } label: { Label("Open in the Qur’an", image: "QuranTab") }
        }
        button("Add to a Program…", "text.badge.plus", .addToProgram)
    }

    @ViewBuilder
    var shared: some View {
        button("Copy", "document.on.document", .copy)
        SharedText(words: words)
    }

    @ViewBuilder var moves: some View {
        button(finishing.title, finishing.symbol, .finish)
        button("Previous", isSideways ? "arrow.backward" : "arrow.up", .previous).disabled(!hasPrevious)
        button("Next", isSideways ? "arrow.forward" : "arrow.down", .next)
    }

    private func button(_ title: LocalizedStringResource, _ symbol: String, _ act: ReadingAct) -> some View {
        Button { self.act(act) } label: { Label { Text(title) } icon: { Image(systemName: symbol) } }
    }
}

extension PracticeMenu {
    /// The menu of one Practice of a sitting.
    init(
        at index: Int, of opening: ReadingOpening, words: PracticeWords, act: @escaping (ReadingAct, Int) -> Void,
        isSideways: Bool = false
    ) {
        let practice = opening.practices[index]
        self.init(
            finishing: Finishing(practice, after: opening.progress(at: index)),
            hasPrevious: index > 0,
            canChangeCount: opening.program.id.ownID != nil && practice.counting.number != nil,
            words: words,
            act: { act($0, index) },
            isSideways: isSideways
        )
    }
}

/// Its acts are left out: they read the sitting as it is when they are called.
extension PracticeMenu: Equatable {
    static func == (one: Self, other: Self) -> Bool {
        one.finishing == other.finishing && one.hasPrevious == other.hasPrevious
            && one.canChangeCount == other.canChangeCount
            && one.words == other.words
    }
}

/// Page's menu and a held text use the parts of a menu that is on no screen, and only a view of its own has the
/// reader's language there.
private struct SharedText: View {
    let words: PracticeWords

    @Environment(\.locale) private var locale

    var body: some View {
        if let shared = words.shared(in: locale) {
            ShareLink(item: shared) { Label("Share", systemImage: "square.and.arrow.up") }
        }
    }
}

struct PracticeMenuLabel: View {
    @ScaledMetric(relativeTo: .largeTitle) var width: CGFloat = 34
    @Environment(\.groundColour) private var colour

    var body: some View {
        Image(systemName: "ellipsis")
            .font(.system(size: width * 0.42, weight: .semibold))
            .foregroundStyle(colour?.text ?? .primary)
            .frame(width: width, height: width)
            .background(colour?.faint ?? .primary.opacity(0.25), in: .circle)
    }
}
