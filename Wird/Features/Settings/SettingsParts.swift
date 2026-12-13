import SwiftUI

/// What a section of Settings is about.
struct SettingsHeading: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(.secondaryLabel))
    }
}

/// A row that leaves the app, ending with ↗.
struct GoesOut: View {
    let title: LocalizedStringKey
    var value: Text?
    var hint: LocalizedStringKey? = "Opens iPhone Settings"
    let url: String

    @Environment(\.openURL) private var openURL

    var body: some View {
        Button {
            URL(string: url).map { openURL($0) }
        } label: {
            LabeledContent {
                HStack(spacing: 10) {
                    value
                    Image(systemName: "arrow.up.forward")
                        .imageScale(.small)
                        .accessibilityHidden(true)
                }
            } label: {
                Text(title).foregroundStyle(Color(.label))
            }
        }
        .accessibilityHint(hint.map { Text($0) } ?? Text(verbatim: ""))
    }
}
