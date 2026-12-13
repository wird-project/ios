import SwiftUI

/// A pop-up's row: its value beside the title, or under it where it does not fit on one line.
struct PopUpRow: View {
    let title: Text
    let value: Text

    var body: some View {
        HStack {
            ViewThatFits(in: .horizontal) {
                HStack {
                    title.foregroundStyle(Color(.label))
                    Spacer()
                    value.lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    title.foregroundStyle(Color(.label))
                    value.font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Image(systemName: "chevron.up.chevron.down").imageScale(.small)
        }
        .foregroundStyle(.tint)
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List {
            Menu {} label: { PopUpRow(title: Text("Days"), value: Text("Every day")) }
        }
    }

    #Preview("Largest text", traits: .largest) {
        List {
            Menu {} label: { PopUpRow(title: Text("Days"), value: Text("Every day")) }
        }
    }
#endif
