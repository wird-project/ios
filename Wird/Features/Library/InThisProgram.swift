import SwiftUI

/// Under a text the Program already holds, which can still be added again.
struct InThisProgram: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark").accessibilityHidden(true)
            Text("In This Program")
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
}
