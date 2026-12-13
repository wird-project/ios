import SwiftUI
import WirdDomain

/// One Practice in the list.
struct PracticeView: View {
    let practice: Practice
    let words: PracticeWords
    let progress: PracticeProgress
    /// How many places it stands after the one being said; below 0 it is past.
    let distance: Int
    /// Whether it is taller than the screen and was just moved on from.
    let leavesUp: Bool
    let place: Text
    let counter: Counter
    let menu: PracticeMenu

    @Environment(\.locale) private var locale

    private var isSaid: Bool { distance == 0 }

    var body: some View {
        UnfoldingWords(words: words, distance: distance, leavesUp: leavesUp) {
            if words.didNotOpen {
                UnreadText { menu.act(.readAgain) }
            }
            if let source = words.source(in: locale) {
                Text(verbatim: source)
                    .font(.footnote)
                    .foregroundStyle(.readingTextSmall)
                    .allowsHitTesting(false)
                    .accessibilitySortPriority(words.origin == .note ? 1 : 0)
            }
            HStack(spacing: 16) {
                CountLine(
                    practice: practice, progress: progress,
                    hold: isSaid ? RingHold(count: counter.touch, complete: counter.finish) : nil
                )
                .modifier(counter)
                if abs(distance) <= 1 {
                    menu.equatable().allowsHitTesting(isSaid)
                } else {
                    PracticeMenuLabel().allowsHitTesting(false)
                }
            }
        }
        .overlay {
            if !isSaid, distance <= 1 {
                Color.clear
                    .accessibilityElement()
                    .accessibilityLabel(distance > 0 ? Text("Next: \(words.opening(in: locale))") : place)
                    .allowsHitTesting(false)
            }
        }
        .padding(.horizontal, 16)
        .accessibilityElement(children: .contain)
        .accessibilitySortPriority(priority)
        .geometryGroup()
    }

    /// The one being said is read first, then the next, then the past from the nearest back.
    private var priority: Double {
        distance < 0 ? Double(distance) : Double(2 - distance)
    }
}

/// A touch changes one Practice, so the others are not worked out again.
extension PracticeView: Equatable {
    static func == (one: Self, other: Self) -> Bool {
        one.practice == other.practice && one.words == other.words && one.progress == other.progress
            && one.distance == other.distance && one.leavesUp == other.leavesUp && one.place == other.place
            && one.counter == other.counter && one.menu == other.menu
    }
}
