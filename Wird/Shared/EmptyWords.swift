import SwiftUI

/// What is missing, and the act that fills it where there is one, high under the title.
struct EmptyWords<Action: View>: View {
    let title: LocalizedStringKey
    let line: LocalizedStringKey?
    @ViewBuilder let action: Action

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let isLarge = textSize.isAccessibilitySize
        VStack(alignment: isLarge ? .leading : .center, spacing: 6) {
            Text(title)
                .font(.title3.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let line {
                Text(line)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            action
                .buttonStyle(.borderless)
                .frame(minHeight: 50)
        }
        .multilineTextAlignment(isLarge ? .leading : .center)
        .frame(maxWidth: .infinity, alignment: isLarge ? .leading : .center)
        .padding(.horizontal, isLarge ? 16 : 40)
        .padding(.top, 24)
    }
}

extension EmptyWords where Action == EmptyView {
    init(title: LocalizedStringKey, line: LocalizedStringKey? = nil) {
        self.init(title: title, line: line) { EmptyView() }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        EmptyWords(title: "No Notes", line: "Notes you add to this Set appear here.")
    }

    #Preview("Largest text, in Arabic", traits: .largest) {
        EmptyWords(title: "No Notes", line: "Notes you add to this Set appear here.")
            .environment(\.locale, Locale(identifier: "ar"))
    }
#endif
