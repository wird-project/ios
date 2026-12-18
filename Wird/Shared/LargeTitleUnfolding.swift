import SwiftUI
import UIKit

/// Shows a page's large title on its first showing when a search field stands under it: put it behind the page's
/// scroll content.
///
/// iOS lays the title out folded on a page that comes without a push, such as a tab's first page, or once the text size
/// changes, and unfolds it only when the page is pulled down. This pulls the page then, as a finger would, and leaves
/// it at its top. Where iOS has already unfolded the title, the page ends at its top all the same.
struct LargeTitleUnfolding: UIViewRepresentable {
    func makeUIView(context _: Context) -> Puller {
        Puller()
    }

    func updateUIView(_: Puller, context _: Context) {}

    final class Puller: UIView {
        private var hasPulled = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard !hasPulled, window != nil else { return }
            hasPulled = true
            pull()
            registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (puller: Puller, _) in puller.pull() }
        }

        private func pull() {
            guard let scroll = enclosingScrollView else { return }
            Task {
                // The bar is laid out a frame or two after the page.
                for _ in 0 ..< 30 where scroll.adjustedContentInset.top == 0 {
                    try? await Task.sleep(for: .milliseconds(16))
                }
                let top = scroll.adjustedContentInset.top
                guard top > 0, scroll.contentOffset.y <= -top else { return }
                scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: -top - Self.pull), animated: false)
                scroll.superview?.layoutIfNeeded()
                scroll.setContentOffset(
                    CGPoint(x: scroll.contentOffset.x, y: -scroll.adjustedContentInset.top), animated: false
                )
            }
        }

        /// As far as a large title is tall: enough for iOS to unfold it.
        private static let pull: CGFloat = 52

        private var enclosingScrollView: UIScrollView? {
            var view = superview
            while let current = view {
                if let scroll = current as? UIScrollView {
                    return scroll
                }
                view = current.superview
            }
            return nil
        }
    }
}
