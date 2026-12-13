import SwiftUI
import WirdDomain
import WirdStore

/// ↩ after a jump, back to where it left from.
struct WayBack: View {
    let page: Int
    let action: () -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: action) { FootSymbol(name: "arrow.uturn.backward") }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Back to Page \(Numerals.string(page, in: locale))")
            .dynamicTypeSize(...DynamicTypeSize.large)
    }
}

/// Page's foot: ↩ after a jump, and the ⋯.
struct ReaderFoot<Back: View, Items: View>: View {
    @ViewBuilder let back: Back
    @ViewBuilder let menu: Items

    var body: some View {
        HStack {
            back
            Spacer(minLength: 0)
            Menu { menu } label: { FootSymbol(name: "ellipsis") }
                .menuOrder(.fixed)
                .buttonStyle(.plain)
                .foregroundColor(nil)
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel("More")
                .dynamicTypeSize(...DynamicTypeSize.large)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}

/// A sign on one of the glass circles at the muṣḥaf's foot.
struct FootSymbol: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .font(.title3.weight(.semibold))
            .frame(width: 50, height: 50)
            .contentShape(.circle)
    }
}

/// The Qur'an reading's own acts, each apart.
struct QuranMenuItems: View {
    let share: ShareReading?
    let contents: () -> Void
    let search: () -> Void
    let settings: () -> Void

    @Environment(LibraryStore.self) private var library
    @Environment(\.locale) private var locale

    var body: some View {
        Section {
            if let share {
                NavigationLink(value: LibraryPlace.program(share.opening.program.id)) {
                    Label("Go to Program", systemImage: "arrow.forward.circle")
                }
            }
            Button("Contents", systemImage: "list.bullet", action: contents)
        }
        if let program = share?.opening.program,
           let shared = program.shared(from: library.collection(of: program), in: locale)
        {
            Section {
                ShareLink(item: shared) {
                    Label("Share Program", systemImage: "square.and.arrow.up")
                }
            }
        }
        Section {
            Button("Search the Qur’an", systemImage: "magnifyingglass", action: search)
        }
        Button("Themes & Settings", systemImage: "textformat.size", action: settings)
    }
}
