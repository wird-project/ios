import SwiftUI
import WirdDomain

/// A Collection's Programs in a plain list.
struct CollectionSection<Row: View>: View {
    let name: String
    let programs: [Program]
    @ViewBuilder let row: (Program) -> Row

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Section {
            if textSize.isAccessibilitySize {
                heading.listRowSeparator(.hidden)
            }
            ForEach(programs) { row($0).listRowInsets(.vertical, 8) }
        } header: {
            if !textSize.isAccessibilitySize {
                heading
            }
        }
    }

    /// A row at the largest text, where a pinned header would cover the list.
    private var heading: some View {
        Text(verbatim: name)
            .font(.title2.bold())
            .foregroundStyle(.primary)
            .accessibilityAddTraits(.isHeader)
    }
}

#if DEBUG
    #Preview("English", traits: .english) {
        List {
            CollectionSection(name: "Ḥiṣn al-Muslim", programs: [.sample, .timedSample]) { ProgramRow(program: $0) }
        }
    }
#endif
