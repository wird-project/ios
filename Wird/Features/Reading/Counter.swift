import SwiftUI
import WirdDomain

/// The one stop VoiceOver counts on, so that moving through the words never adds a count.
struct Counter: ViewModifier {
    let index: Int
    let label: Text
    let hint: Text?
    let focus: AccessibilityFocusState<Int?>.Binding
    let touch: () -> Void
    let next: (() -> Void)?
    let previous: (() -> Void)?
    let finishing: Finishing
    let finish: () -> Void

    func body(content: Content) -> some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityHint(hint ?? Text(verbatim: ""))
            .accessibilityInputLabels([Text("Count")])
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, touch)
            // VoiceOver offers them from the last to the first.
            .accessibilityActions {
                Button(action: finish) { Text(finishing.title) }
                if let previous {
                    Button("Previous", action: previous)
                }
                if let next {
                    Button("Next", action: next)
                }
            }
            .accessibilityFocused(focus, equals: index)
    }
}

/// Its actions are left out: they read the sitting as it is when they are called.
extension Counter: Equatable {
    static func == (one: Self, other: Self) -> Bool {
        one.index == other.index && one.label == other.label && one.hint == other.hint
            && (one.next == nil) == (other.next == nil) && (one.previous == nil) == (other.previous == nil)
            && one.finishing == other.finishing
    }
}

extension Practice {
    /// Where its count stands, said in full when VoiceOver arrives on it.
    func spoken(of progress: PracticeProgress, isOwn: Bool, in locale: Locale) -> Text {
        switch counting {
        case .once:
            return progress.isCompleted ? Text("Complete") : Text("Not yet complete")
        case .unending:
            return Text("Count, \(progress.count.written(in: locale))")
        case let .upTo(total), let .past(total):
            if progress.count > total, let tally = tally(of: progress, in: locale) {
                return tally
            }
            let count = (progress.isCompleted ? total : progress.count).written(in: locale)
            return isOwn
                ? Text("My count, \(count) of \(total.written(in: locale))")
                : Text("Count, \(count) of \(total.written(in: locale))")
        }
    }

    func hint(after progress: PracticeProgress) -> Text? {
        guard !progress.isCompleted, progress.count == 0 else { return nil }
        return counting == .once ? Text("Double-tap to complete") : Text("Double-tap to count")
    }

    /// What VoiceOver says after a touch: the new number alone, or that it is finished.
    func answer(after progress: PracticeProgress, in locale: Locale) -> String {
        let count = Numerals.string(progress.count, in: locale)
        switch counting {
        case .once:
            return String(localized: "Complete")
        case .unending:
            return count
        case let .upTo(total), let .past(total):
            if progress.isCompleted, progress.count <= total {
                return String(localized: "Count reached")
            }
            return progress.count > total
                ? count
                : String(localized: "\(count) of \(Numerals.string(total, in: locale))")
        }
    }
}
