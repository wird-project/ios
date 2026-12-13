import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// A Collection on a shelf: its book, its name, and who it is by.
struct LibraryRow: View {
    let id: ContentID
    let name: (text: String, isArabic: Bool)?
    let subtitle: Text
    let colour: CollectionColour

    var body: some View {
        NavigationLink(value: LibraryPlace.collection(id)) {
            ShelfRow(subtitle: subtitle) {
                CollectionCover(name: name?.text, colour: colour, width: 30)
            } title: {
                name.map { Text.name($0) }
            }
        }
        .buttonStyle(.plain)
    }
}

extension LibraryRow {
    init(own: OwnCollection, programs: Int) {
        self.init(
            id: own.id, name: (own.name, false), subtitle: Text("\(programs) Programs"),
            colour: own.colour
        )
    }

    init(shipped: ShippedCollection) {
        self.init(
            id: .shipped(shipped.id),
            name: shipped.display(arabicUI: false),
            subtitle: Text(verbatim: shipped.author ?? ""),
            colour: shipped.colour.flatMap(CollectionColour.init) ?? .rosewood
        )
    }
}

/// A row of the Library: something at its start, a title and a line, a chevron, and the separator from the words' edge.
private struct ShelfRow<Leading: View, Title: View>: View {
    let subtitle: Text?
    @ViewBuilder let leading: Leading
    @ViewBuilder let title: Title

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 16) {
                if !textSize.isAccessibilitySize {
                    leading
                }
                VStack(alignment: .leading, spacing: 1) {
                    title.font(.body.weight(.semibold)).foregroundStyle(.primary)
                    subtitle?.font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
            Divider().padding(.leading, textSize.isAccessibilitySize ? 0 : 46)
        }
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }
}
