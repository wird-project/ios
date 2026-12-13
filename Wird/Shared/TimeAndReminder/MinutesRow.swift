import SwiftUI
import WirdDomain

/// A time in words, and Apple's stepper, which moves it by five minutes.
struct MinutesRow: View {
    let value: String
    let range: ClosedRange<Int>
    @Binding var minutes: Int

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text(verbatim: value)
                .frame(maxWidth: .infinity, alignment: .leading)
            Stepper(value: $minutes, in: range, step: Reminder.step) { Text(verbatim: value) }
                .labelsHidden()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityValue(spoken)
        .accessibilityHint("Swipe up to move it 5 minutes later, down to move it 5 minutes earlier.")
        .accessibilityAdjustableAction { move(by: $0 == .increment ? Reminder.step : -Reminder.step) }
        .accessibilityAction(named: "Earlier, 5 minutes") { move(by: -Reminder.step) }
        .accessibilityAction(named: "Later, 5 minutes") { move(by: Reminder.step) }
    }

    private var spoken: Text {
        switch minutes {
        case range.lowerBound: Text("\(value), \(Text("the earliest"))")
        case range.upperBound: Text("\(value), \(Text("the latest"))")
        default: Text(verbatim: value)
        }
    }

    private func move(by step: Int) {
        minutes = min(max(minutes + step, range.lowerBound), range.upperBound)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        @Previewable @State var minutes = 10
        List { MinutesRow(value: "\(minutes) min after", range: -60 ... 60, minutes: $minutes) }
    }
#endif
