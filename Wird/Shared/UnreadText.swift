import SwiftUI

/// Stands where a text could not be read, with a way to read it again.
struct UnreadText: View {
    let tryAgain: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This text didn’t open.")
            Button("Try Again", action: tryAgain)
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
    #Preview("Largest text", traits: .largest) {
        UnreadText {}.padding()
    }
#endif
