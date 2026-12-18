import SwiftUI
import WirdDomain
import WirdStore
import WirdUI

/// The Library's first page: the reader's own Collections and Notes as two places, then the app's Collections. Once
/// something is typed in its field, what the Library holds that says it takes the page's place.
struct LibraryView: View {
    @Environment(LibraryStore.self) private var library
    @Environment(NoteStore.self) private var notes
    @Environment(Corpus.self) private var corpus
    @Environment(SearchIndex.self) private var index
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.locale) private var locale

    @State private var path = NavigationPath()
    @State private var typed = ""
    /// What the field last found, kept while a result is open; none once the field is empty.
    @State private var found: SearchFound?

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if let found {
                    List {
                        SearchResults(
                            found: found, scope: .constant(.library), open: { path.append($0) },
                            suggest: { typed = $0 }
                        )
                    }
                    .listStyle(.plain)
                } else {
                    shelf
                }
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle("Library")
            .searchable(
                text: $typed, placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: textSize.isAccessibilitySize ? Text("Search") : Text("Search Library")
            )
            .libraryPages { path.append($0) }
            .navigationDestination(for: SearchView.Opened.self) { opened in
                FoundPage(opened: opened, found: found ?? SearchFound()) { path.append($0) }
            }
        }
        .saysFound(found?.said(in: .library, locale: locale) ?? "", typed: found?.typed ?? "")
        .task(id: "\(typed)\u{0}\(path.isEmpty)") { await find(typed.trimmingCharacters(in: .whitespaces)) }
    }

    private var shelf: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                places
                if !library.shippedCollections.isEmpty {
                    Text("Wird Collections")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .padding(EdgeInsets(top: 28, leading: 16, bottom: 2, trailing: 16))
                    Text("Programs from the books, ready to read")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(EdgeInsets(top: 0, leading: 16, bottom: 4, trailing: 16))
                    ForEach(library.shippedCollections) { LibraryRow(shipped: $0) }
                }
            }
            .padding(.bottom, 24)
            .background(LargeTitleUnfolding())
        }
    }

    private func find(_ typed: String) async {
        guard !typed.isEmpty else {
            found = nil
            return
        }
        if let found = await SearchSources.found(
            typed, index: index, corpus: corpus, library: library, notes: notes, leavingTheQuran: true
        ) {
            self.found = found
        }
    }

    private var places: some View {
        let own = library.ownCollections.prefix(3)
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            Place(
                name: "My Collections",
                line: "Programs you put together",
                symbol: "square.stack",
                place: .mine,
                isEmpty: own.isEmpty
            ) {
                ForEach(own) { CollectionCover(name: $0.name, colour: $0.colour, width: 46) }
            }
            Place(
                name: "My Notes",
                line: "Your own words, to read in a Program",
                symbol: "doc.text",
                place: .notes,
                isEmpty: notes.all.isEmpty
            ) {
                WrittenPage(widths: [24, 17, 22, 14, 20])
                WrittenPage(widths: [20, 24, 15, 22, 17])
                WrittenPage(widths: [22, 16, 24, 19, 14])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(EdgeInsets(top: 6, leading: 16, bottom: 2, trailing: 16))
    }
}

/// One of the reader's own places on the Library: what it holds, or its symbol before it holds anything, then its
/// name and line.
private struct Place<Art: View>: View {
    let name: LocalizedStringKey
    let line: LocalizedStringKey
    let symbol: String
    let place: LibraryPlace
    let isEmpty: Bool
    @ViewBuilder let art: Art

    var body: some View {
        NavigationLink(value: place) {
            VStack(alignment: .leading, spacing: 10) {
                Group {
                    if isEmpty {
                        Image(systemName: symbol)
                            .font(.system(size: 34))
                            .foregroundStyle(.secondary)
                    } else {
                        HStack(alignment: .bottom, spacing: 6) { art }
                    }
                }
                .frame(height: 76, alignment: .leading)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    Text(line)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: Corner.card))
            .contentShape(.rect(cornerRadius: Corner.card))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}

/// A small page of writing, the Notes place's picture once the reader has written one.
private struct WrittenPage: View {
    let widths: [CGFloat]

    var body: some View {
        VStack(alignment: .leading, spacing: 4.5) {
            ForEach(Array(widths.enumerated()), id: \.offset) { line, width in
                Capsule()
                    .fill(line == 0 ? AnyShapeStyle(.secondary) : AnyShapeStyle(.tertiary))
                    .frame(width: width, height: 2.5)
            }
        }
        .padding(EdgeInsets(top: 8, leading: 6, bottom: 0, trailing: 0))
        .frame(width: 46, height: 64, alignment: .topLeading)
        .background(Color(.systemBackground), in: .rect(cornerRadius: 4))
        .shadow(color: .black.opacity(0.12), radius: 1.5, y: 1)
    }
}

#if DEBUG
    #Preview {
        LibraryView().models(.withNotes())
    }
#endif
