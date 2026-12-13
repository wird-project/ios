import SwiftUI
import WirdDomain
import WirdStore

/// A Collection's details: its name, its description and its colour. Empty, it makes a new one.
struct EditCollectionSheet: View {
    var collection: OwnCollection?

    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var summary = ""
    @State private var colour = CollectionColour.rosewood
    @State private var isLoaded = false
    @FocusState private var isNaming: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    CollectionCover(name: isUnnamed ? nil : name, colour: colour, width: 96)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
                .listSectionMargins(.vertical, 0)
                Section {
                    field("Name") { TextField("Name", text: $name).focused($isNaming) }
                    field("Description") {
                        TextField("Description", text: $summary, prompt: Text("A line for yourself, if you want one"))
                    }
                }
                .listRowBackground(Color(.secondarySystemBackground))
                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 16) {
                        ForEach(CollectionColour.allCases, id: \.self, content: swatch)
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Color(.secondarySystemBackground))
                } header: {
                    HStack {
                        Text("Colour").font(.headline).foregroundStyle(Color(.label))
                        Spacer()
                        Text(colour.name).font(.body).foregroundStyle(.secondary).accessibilityHidden(true)
                    }
                    .textCase(nil)
                    .accessibilityAddTraits(.isHeader)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(.systemBackground))
            .navigationTitle(collection == nil ? "New Collection" : "Edit Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    CloseButton(hasChanges: hasChanges)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", role: .confirm) {
                        save()
                        dismiss()
                    }
                    .disabled(isUnnamed)
                }
            }
        }
        .asksBeforeLosing(hasChanges)
        .onAppear(perform: load)
    }

    private func field(_ label: LocalizedStringKey, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            content().accessibilityLabel(Text(label))
        }
    }

    private func swatch(_ choice: CollectionColour) -> some View {
        let isChosen = choice == colour
        return Button { colour = choice } label: {
            Circle()
                .fill(choice.swatch)
                .overlay { Circle().strokeBorder(.separator, lineWidth: choice == .parchment ? 1 : 0) }
                .padding(isChosen ? 5 : 0)
                .overlay { Circle().strokeBorder(.secondary, lineWidth: isChosen ? 3 : 0) }
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(choice.name))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var hasChanges: Bool {
        isLoaded && (name != (collection?.name ?? "") || summary != (collection?.summary ?? "")
            || colour != (collection?.colour ?? fresh))
    }

    private var isUnnamed: Bool {
        name.allSatisfy(\.isWhitespace)
    }

    private var fresh: CollectionColour {
        .unused(besides: library.ownCollections.map(\.colour))
    }

    private func load() {
        guard !isLoaded else { return }
        name = collection?.name ?? ""
        summary = collection?.summary ?? ""
        colour = collection?.colour ?? fresh
        isLoaded = true
        isNaming = collection == nil
    }

    private func save() {
        let summary = summary.allSatisfy(\.isWhitespace) ? nil : summary
        if let collection {
            library.renameCollection(collection.id, name: name, summary: summary, colour: colour)
        } else {
            library.createCollection(name: name, summary: summary, colour: colour)
        }
    }
}
