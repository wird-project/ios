import SwiftUI

/// The reader's own last searches, newest first, once each. They are kept as lines.
struct RecentSearches: RawRepresentable, Equatable {
    private(set) var words: [String]

    private static let most = 10

    init(rawValue: String = "") {
        words = rawValue.split(separator: "\n").map(String.init)
    }

    var rawValue: String { words.joined(separator: "\n") }

    mutating func keep(_ typed: String) {
        let typed = typed.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty else { return }
        words = Array(([typed] + words.filter { $0 != typed }).prefix(Self.most))
    }

    mutating func remove(at offsets: IndexSet) {
        words.remove(atOffsets: offsets)
    }

    mutating func clear() {
        words = []
    }
}

/// The recent searches, each searched again by a tap and taken out by a swipe.
struct RecentSearchesList: View {
    @Binding var recent: RecentSearches
    let search: (String) -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        layout {
            Text("Recent")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button("Clear") { recent.clear() }
                .buttonStyle(.borderless)
                .foregroundStyle(.tint)
        }
        .padding(.top, 20)
        .listRowSeparator(.hidden)
        ForEach(recent.words, id: \.self) { words in
            Button { search(words) } label: {
                Label { Text(verbatim: words).foregroundStyle(Color(.label)) } icon: {
                    Image(systemName: "magnifyingglass").foregroundStyle(.tint)
                }
            }
            .listRowSeparator(words == recent.words.first ? .hidden : .visible, edges: .top)
            .listRowSeparator(words == recent.words.last ? .hidden : .visible, edges: .bottom)
        }
        .onDelete { recent.remove(at: $0) }
    }
}
