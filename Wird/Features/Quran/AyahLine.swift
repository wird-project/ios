import SwiftUI
import WirdDomain
import WirdUI

/// One āyah in Lines: the one read whole, with its reference and ⋯ under it, the others faded and smaller.
struct AyahLine<Menu: View>: View {
    let words: PracticeWords
    let distance: Int
    let leavesUp: Bool
    /// In a share: whether it is marked read. `nil` read freely.
    let isRead: Bool?
    let isBookmarked: Bool
    let complete: () -> Void
    let previous: (() -> Void)?
    let next: (() -> Void)?
    let menu: Menu

    @Environment(\.locale) private var locale

    var body: some View {
        UnfoldingWords(words: words, distance: distance, leavesUp: leavesUp) {
            HStack(spacing: 8) {
                place
                    .allowsHitTesting(false)
                    .modifier(AyahStop(
                        name: words.source(in: locale) ?? "", isRead: isRead, complete: complete, previous: previous,
                        next: next
                    ))
                Spacer()
                    .allowsHitTesting(false)
                if isBookmarked {
                    BookmarkSign()
                }
                menu
            }
        }
        .padding(.horizontal, 20)
        .allowsHitTesting(distance == 0)
        .accessibilityHidden(distance != 0)
    }

    private var place: some View {
        HStack(spacing: 8) {
            if let isRead {
                Ring(isRead ? 1 : 0, done: Text("Complete"), doneStyle: .secondary, width: 34)
            }
            if let source = words.source(in: locale) {
                Text(verbatim: source)
                    .font(.subheadline)
                    .foregroundStyle(.readingTextSmall)
            }
        }
    }
}

/// The one stop VoiceOver marks an āyah read on, in a share, and goes on from to the next.
private struct AyahStop: ViewModifier {
    let name: String
    let isRead: Bool?
    let complete: () -> Void
    let previous: (() -> Void)?
    let next: (() -> Void)?

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: name))
            .accessibilityValue(isRead == true ? Text(Self.read) : Text(verbatim: ""))
            .accessibilityHint(isRead == false ? Text("Double-tap to complete") : Text(verbatim: ""))
            .accessibilityAddTraits(isRead == nil ? [] : .isButton)
            .accessibilityAction { complete() }
            // VoiceOver offers them from the last to the first.
            .accessibilityActions {
                if let previous {
                    Button("Previous", action: previous)
                }
                if let next {
                    Button("Next", action: next)
                }
            }
    }

    private static let read = LocalizedStringResource("reading.ayah-complete", defaultValue: "Complete")
}

/// A move changes the few that unfold, so the others are not worked out again.
extension AyahLine: Equatable {
    static func == (one: Self, other: Self) -> Bool {
        one.words == other.words && one.distance == other.distance && one.leavesUp == other.leavesUp
            && one.isRead == other.isRead && one.isBookmarked == other.isBookmarked
    }
}
