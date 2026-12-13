import SwiftUI
import WirdDomain

/// Shaped like a Program, in a box of its own: an empty window, and its name in bold.
struct AddProgramButton: View {
    var title: LocalizedStringKey = "Add Program"
    let add: () -> Void

    var body: some View {
        Button(action: add) { Self.label(title) }.buttonStyle(.plain)
    }

    static func label(_ title: LocalizedStringKey) -> some View {
        row(title)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: Size.card, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: Corner.card))
            .contentShape(.rect)
    }

    /// The window and the bold name, for a list that draws the box itself.
    static func row(_ title: LocalizedStringKey, hasPicture: Bool = true) -> some View {
        HStack(spacing: 12) {
            if hasPicture {
                Image("cover-add")
                    .resizable()
                    .frame(width: Size.rowPicture, height: Size.rowPicture)
                    .clipShape(.rect(cornerRadius: Corner.picture))
                    .accessibilityIgnoresInvertColors()
                    .accessibilityHidden(true)
            }
            Text(title).font(.body.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        AddProgramButton {}
    }
#endif
