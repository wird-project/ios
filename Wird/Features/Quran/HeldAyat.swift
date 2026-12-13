import SwiftUI
import UIKit
import WirdDomain

/// The āyāt of a page, each in a view of its own: the system lifts that one, on a plate, over its menu. SwiftUI's own
/// context menu gives a lifted view no plate.
struct HeldAyat: UIViewRepresentable {
    let page: MushafPage
    let layout: MushafLayout
    let marks: MushafMarks
    let groups: (WirdLanguage, Int) -> [[AyahAct]]
    let act: (AyahAct, AyahText) -> Void

    @Environment(Corpus.self) private var corpus

    func makeUIView(context _: Context) -> AyatView {
        AyatView()
    }

    /// The words of the āyah Search opened that hold what was typed, by their place in it.
    private func found(in ayahID: Int) -> Set<Int> {
        guard let typed = marks.lookedUp?.typed, marks.lookedUp?.ayat.contains(ayahID) == true else { return [] }
        return Set(page.lines.flatMap(\.words).filter { word in
            word.ayahID == ayahID && !word.isAyahEnd && SearchText.says(word.text, typed)
        }.map(\.position))
    }

    func updateUIView(_ view: AyatView, context: Context) {
        let language = corpus.language
        let isDark = context.environment.colorScheme == .dark
        let colour = context.environment.groundColour
        view.overrideUserInterfaceStyle = isDark ? .dark : .light
        view.plate = if let colour {
            UIColor(isDark ? colour.box : colour.page)
        } else {
            isDark ? .secondarySystemBackground : .systemBackground
        }
        view.menu = { ayah in
            UIMenu(children: groups(language, ayah.id).map { group in
                UIMenu(options: .displayInline, children: group.map { act in
                    UIAction(title: String(localized: act.title), image: UIImage(systemName: act.symbol)) { _ in
                        self.act(act, ayah)
                    }
                })
            })
        }
        view.show(page.ayat.map { ayah in
            AyatView.Ayah(
                text: ayah, marks: layout.marks.filter { $0.ayahID == ayah.id }, bands: layout.bands(of: ayah.id),
                isFaded: marks.fades(ayah.id, on: page), isStopped: marks.stopped == ayah.id,
                isBookmarked: marks.bookmarked?.contains(ayah.id) == true, found: found(in: ayah.id), colour: colour
            )
        })
    }
}
