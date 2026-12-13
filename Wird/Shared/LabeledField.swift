import SwiftUI
import WirdDomain

/// A Program's Name or Description: its label over its field, read as one.
struct LabeledField<Content: View>: View {
    let label: LocalizedStringKey
    @ViewBuilder let content: Content

    init(_ label: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            content.accessibilityLabel(Text(label))
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List {
            LabeledField("Name") { TextField("Name", text: .constant("Before sleep")) }
        }
    }

    #Preview("Largest text", traits: .largest) {
        List {
            LabeledField("Name") { TextField("Name", text: .constant("Before sleep")) }
        }
    }
#endif
