import SwiftUI
import UIKit
import WirdDomain

/// The page's āyāt in UIKit, one view an āyah, with the menu a hold opens.
final class AyatView: UIView, UIContextMenuInteractionDelegate {
    struct Ayah {
        let text: AyahText
        let marks: [MushafLayout.Mark]
        let bands: [CGRect]
        let isFaded: Bool
        let isStopped: Bool
        let isBookmarked: Bool
        let found: Set<Int>
        let colour: GroundColour?

        /// The very same lines, and not only the same words: those are already drawn.
        func isDrawn(as other: Ayah?) -> Bool {
            marks.first?.line === other?.marks.first?.line && bands == other?.bands
                && isFaded == other?.isFaded && isStopped == other?.isStopped
                && isBookmarked == other?.isBookmarked && found == other?.found && colour == other?.colour
        }
    }

    var plate = UIColor.systemBackground
    var menu: (AyahText) -> UIMenu = { _ in UIMenu() }
    private var inks: [AyahInk] = []
    private var held = CGPoint.zero

    init() {
        super.init(frame: .zero)
        addInteraction(UIContextMenuInteraction(delegate: self))
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError()
    }

    func show(_ ayat: [Ayah]) {
        while inks.count < ayat.count {
            let ink = AyahInk()
            inks.append(ink)
            addSubview(ink)
        }
        zip(inks, ayat).forEach { $0.ayah = $1 }
    }

    func contextMenuInteraction(
        _: UIContextMenuInteraction, configurationForMenuAtLocation place: CGPoint
    ) -> UIContextMenuConfiguration? {
        guard let ayah = inks.compactMap(\.ayah).first(where: { $0.bands.contains { $0.contains(place) } }) else {
            return nil
        }
        held = place
        let menu = menu(ayah.text)
        return UIContextMenuConfiguration(identifier: ayah.text.id as NSNumber, actionProvider: { _ in menu })
    }

    func contextMenuInteraction(
        _: UIContextMenuInteraction, configuration _: UIContextMenuConfiguration,
        highlightPreviewForItemWithIdentifier id: any NSCopying
    ) -> UITargetedPreview? {
        lifted(id)
    }

    func contextMenuInteraction(
        _: UIContextMenuInteraction, configuration _: UIContextMenuConfiguration,
        dismissalPreviewForItemWithIdentifier id: any NSCopying
    ) -> UITargetedPreview? {
        lifted(id)
    }

    private func lifted(_ id: any NSCopying) -> UITargetedPreview? {
        guard let window, let ink = inks.first(where: { $0.ayah?.text.id == id as? Int }) else { return nil }
        let look = UIPreviewParameters()
        look.backgroundColor = plate
        look.visiblePath = UIBezierPath(cgPath: ink.shape(near: held.y, within: window.bounds.height * 0.4).cgPath)
        return UITargetedPreview(view: ink, parameters: look)
    }
}
