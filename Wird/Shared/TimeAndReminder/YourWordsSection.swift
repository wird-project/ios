import SwiftUI
import WirdDomain

/// The reader's own line on a reminder, in place of the Program's name.
struct YourWordsSection: View {
    @Binding var words: String?

    @FocusState private var isTyping: Bool

    var body: some View {
        Section {
            HStack(spacing: 8) {
                ZStack(alignment: .leading) {
                    if words == nil {
                        Text("Write a short line")
                            .foregroundStyle(Color(.placeholderText))
                            .accessibilityHidden(true)
                            .onTapGesture { isTyping = true }
                    }
                    TextField("", text: Binding { words ?? "" } set: { words = $0.isEmpty ? nil : $0 })
                        .focused($isTyping)
                        .submitLabel(.done)
                        .accessibilityLabel("Your Words")
                }
                if words != nil {
                    Button { words = nil } label: {
                        Label("Clear text", systemImage: "xmark.circle.fill")
                            .labelStyle(.iconOnly)
                            .padding(14)
                            .contentShape(.rect)
                    }
                    .padding(-14)
                    .buttonStyle(.plain)
                    .foregroundStyle(.tertiary)
                }
            }
        } header: {
            Text.timeHeading("Your Words")
        } footer: {
            Text("Shown on the reminder in place of the Program’s name. Leave it empty to show the name.")
        }
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        @Previewable @State var words: String?
        List { YourWordsSection(words: $words) }
    }
#endif
