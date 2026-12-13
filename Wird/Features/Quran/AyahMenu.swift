import SwiftUI
import WirdDomain

/// The ⋯ under an āyah in Lines and Scroll.
struct AyahMenu: View {
    let ayahID: Int
    let isBookmarked: Bool
    @Binding var reading: MushafReading
    let words: PracticeWords
    let act: (AyahAct, Int) -> Void

    @Environment(Corpus.self) private var corpus
    @Environment(\.locale) private var locale

    var body: some View {
        Menu {
            ControlGroup {
                if reading.share != nil {
                    Button(
                        LocalizedStringResource("reading.ayah-complete", defaultValue: "Complete"),
                        systemImage: "checkmark.circle"
                    ) { $reading.complete(ayahID) }
                }
                Button("Previous", systemImage: "arrow.up") { step(-1) }
                Button("Next", systemImage: "arrow.down") { step(1) }
            }
            Section {
                if reading.share == nil {
                    button(isBookmarked ? .removeBookmark : .addBookmark)
                }
                button(.addToProgram)
                button(.copy)
                if let shared = words.shared(in: locale) {
                    ShareLink(item: shared) { Label("Share", systemImage: "square.and.arrow.up") }
                }
            }
            button(.settings)
        } label: {
            PracticeMenuLabel()
        }
        .menuOrder(.fixed)
        .buttonStyle(.plain)
        .foregroundColor(nil)
        .accessibilityLabel("More")
    }

    private func button(_ act: AyahAct) -> some View {
        Button { self.act(act, ayahID) } label: { Label { Text(act.title) } icon: { Image(systemName: act.symbol) } }
    }

    private func step(_ step: Int) {
        $reading.step(step, from: ayahID, in: reading.share?.ayat ?? corpus.parts.ayat)
    }
}

extension Binding where Value == MushafReading {
    /// In a share, marks an āyah read and moves on.
    func complete(_ ayahID: Int) {
        guard wrappedValue.share != nil else { return }
        wrappedValue.move(to: ayahID)
        if wrappedValue.complete() {
            announce(String(localized: "Complete"))
        }
    }

    /// To the āyah after this one or before it, marking nothing. Says whether there is one.
    @discardableResult
    func step(_ step: Int, from ayahID: Int, in ayat: [Int]) -> Bool {
        guard let index = ayat.firstIndex(of: ayahID), ayat.indices.contains(index + step) else { return false }
        wrappedValue.move(to: ayat[index + step])
        return true
    }
}
