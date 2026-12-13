import SwiftUI
import WirdDomain
import WirdStore

/// The reading screen, which goes from one sitting to the next in its place.
struct ReadingScreen: View {
    let program: Program
    let entry: MyWirdEntry?
    var door = ReadingDoor.program
    var again = false
    /// The Practice it opens at, in place of where the sitting was left.
    var start: ContentID?

    @Environment(Openings.self) private var openings
    @Environment(LibraryStore.self) private var library
    @Environment(SittingStore.self) private var sittings
    @Environment(\.dismiss) private var dismiss
    @State private var opening: ReadingOpening?
    @State private var first: UUID?

    var body: some View {
        ZStack {
            if let opening = Binding($opening) {
                ReadingView(opening: opening, start: opening.wrappedValue.sitting.id == first ? start : nil)
                    .id(opening.wrappedValue.sitting.id)
            }
        }
        .onAppear {
            opening = opening ?? openings.reading(program, as: entry, from: door, again: again)
            first = first ?? opening?.sitting.id
        }
        .keepsAwake()
        .onChange(of: sittings.revision) { opening = opening.map(openings.standing) }
        .onChange(of: library.programs.contains { $0.id == opening?.program.id ?? program.id }) { _, stands in
            if !stands {
                dismiss()
            }
        }
    }
}

#if DEBUG
    #Preview("Lines") {
        ReadingPreview { opening, _ in
            NavigationStack { ReadingScreen(program: opening.program, entry: nil) }
        }
    }

    #Preview("Scroll, one said") {
        ReadingPreview(said: 1, mode: .scroll) { opening, _ in
            NavigationStack { ReadingScreen(program: opening.program, entry: nil) }
        }
    }

    #Preview("Page, in Arabic") {
        ReadingPreview(mode: .page, language: .arabic) { opening, _ in
            NavigationStack { ReadingScreen(program: opening.program, entry: nil) }
        }
    }

    #Preview("The end") {
        ReadingPreview(10501, said: 2) { opening, _ in
            NavigationStack { ReadingScreen(program: opening.program, entry: nil) }
        }
    }
#endif
