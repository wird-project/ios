import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// What a search found under its kinds, or that it found nothing.
struct SearchResults: View {
    let found: SearchFound
    @Binding var scope: SearchFound.Scope
    let open: (SearchView.Opened) -> Void
    /// Searches another word in place of the one typed.
    let suggest: (String) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    private var typed: String { found.typed }

    var body: some View {
        if let missing = found.missing {
            NoSuchAyah(asked: missing)
                .listRowSeparator(.hidden)
            FoundRows(items: found.places) { FoundPlace(find: $0, typed: typed, open: open) }
        } else if found.isEmpty, let nearest = found.nearest {
            EmptyWords(title: "No Results for “\(typed)”", line: nil) {
                Button { suggest(nearest) } label: {
                    Text("Did you mean “\(nearest)”?")
                        .multilineTextAlignment(textSize.isAccessibilitySize ? .leading : .center)
                }
            }
            .listRowSeparator(.hidden)
        } else if found.isEmpty {
            EmptyWords(title: "No Results for “\(typed)”", line: "Check the spelling, or try another word.")
                .accessibilityElement(children: .combine)
                .listRowSeparator(.hidden)
        } else if found.kinds(in: scope).isEmpty {
            EmptyWords(title: "No Results for “\(typed)”")
                .listRowSeparator(.hidden)
        } else {
            ForEach(found.kinds(in: scope), id: \.self) { kind in
                heading(kind)
                    .listRowInsets(EdgeInsets(top: 20, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
                FoundOfKind(kind: kind, found: found, most: found.shown(of: kind, in: scope), open: open)
            }
        }
    }

    private func heading(_ kind: SearchFound.Kind) -> some View {
        let count = found.count(of: kind)
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text(kind.title)
                .font(.title2.bold())
                .foregroundStyle(Color(.label))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if count > found.shown(of: kind, in: scope) {
                Button("All \(Numerals.string(count, in: locale))") {
                    if kind == .programs, scope == .all {
                        scope = .programs
                    } else {
                        open(.all(kind))
                    }
                }
                .font(.body)
                .buttonStyle(.borderless)
                .foregroundStyle(.tint)
                .accessibilityLabel(Text("\(Text("All \(Numerals.string(count, in: locale))")), \(Text(kind.title))"))
            }
        }
    }
}

/// Every text of one kind that was found, in the book's or the muṣḥaf's order, under how many there are.
struct AllFound: View {
    let kind: SearchFound.Kind
    let found: SearchFound
    let open: (SearchView.Opened) -> Void

    var body: some View {
        List {
            if let count {
                count
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 6, trailing: 16))
                    .listRowSeparator(.hidden)
            }
            FoundOfKind(kind: kind, found: found, most: .max, open: open)
        }
        .listStyle(.plain)
        .navigationTitle(kind.title)
        .environment(\.defaultMinListRowHeight, 0)
        .navigationBarTitleDisplayMode(.large)
    }

    /// How many texts said what was typed; the Programs have no such line.
    private var count: Text? {
        switch kind {
        case .programs: nil
        case .quran: Text("\(found.ayat.count) āyāt say “\(found.typed)”")
        case .adhkar: Text("\(found.adhkar.count) adhkar say “\(found.typed)”")
        case .notes: Text("notes \(found.notes.count)")
        }
    }
}

/// The first of a kind, as many as `most`.
private struct FoundOfKind: View {
    let kind: SearchFound.Kind
    let found: SearchFound
    let most: Int
    let open: (SearchView.Opened) -> Void

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        switch kind {
        case .programs:
            FoundRows(items: Array(found.inPrograms.prefix(most))) { find in
                switch find {
                case let .collection(collection):
                    NavigationLink(value: SearchView.Opened.collection(collection.id)) {
                        CollectionRow(collection: collection)
                    }
                case let .program(program):
                    NavigationLink(value: SearchView.Opened.program(program.id)) {
                        ProgramRow(
                            program: program, detail: program.detail(in: locale, isLarge: textSize.isAccessibilitySize)
                        )
                    }
                }
            }
        case .quran:
            FoundRows(items: Array(found.quran.prefix(most))) { FoundPlace(find: $0, typed: found.typed, open: open) }
        case .adhkar:
            FoundRows(items: Array(found.adhkar.prefix(most))) { dhikr in
                Button { open(.dhikr(dhikr.id)) } label: { DhikrWords(dhikr: dhikr, typed: found.typed) }
            }
        case .notes:
            FoundRows(items: Array(found.notes.prefix(most))) { note in
                Button { open(.note(note.id)) } label: { FoundNote(note: note, typed: found.typed) }
            }
        }
    }
}

/// A Collection of the reader's own among the Programs found, its book where a Program has its picture.
private struct CollectionRow: View {
    let collection: OwnCollection

    @Environment(LibraryStore.self) private var library
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 12) {
            if !textSize.isAccessibilitySize {
                CollectionCover(name: collection.name, colour: collection.colour, width: 30)
                    .frame(width: Size.rowPicture, height: Size.rowPicture)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: collection.name).font(.body)
                Text("\(library.ownPrograms(in: collection.id).count) Programs")
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Rows with lines between them, none above the first or under the last.
private struct FoundRows<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row

    var body: some View {
        ForEach(items) { item in
            row(item)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .listRowSeparator(item.id == items.first?.id ? .hidden : .visible, edges: .top)
                .listRowSeparator(item.id == items.last?.id ? .hidden : .visible, edges: .bottom)
        }
    }
}

extension SearchFound.Kind {
    var title: LocalizedStringKey {
        switch self {
        case .programs: "Programs"
        case .quran: "Qur’an"
        case .adhkar: "Adhkar"
        case .notes: "Notes"
        }
    }
}
