import SwiftUI

/// What takes a row away at once, where a list is being edited.
struct MinusButton: View {
    let name: String
    let remove: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button(action: remove) {
            Image(systemName: "minus.circle.fill")
                .font(.title2)
                .symbolRenderingMode(.multicolor)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(minWidth: 44, minHeight: 44, alignment: textSize.isAccessibilitySize ? .leading : .center)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Remove \(name)")
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        MinusButton(name: "Morning") {}
    }
#endif
