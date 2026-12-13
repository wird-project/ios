import SwiftUI
import UIKit

/// Nothing dims the page under the sheet, so that its ground is seen as it is. The system then gives the page its
/// touches back: this takes them, and a touch there closes the sheet and does nothing else.
struct OutsideTouch: UIViewRepresentable {
    let close: () -> Void

    func makeUIView(context _: Context) -> Finder {
        Finder()
    }

    func updateUIView(_ finder: Finder, context _: Context) {
        finder.close = close
    }

    static func dismantleUIView(_ finder: Finder, coordinator _: ()) {
        finder.cover.removeFromSuperview()
    }

    final class Finder: UIView {
        var close: () -> Void = {}
        let cover = UIView()

        init() {
            super.init(frame: .zero)
            cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            cover.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(touched)))
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) {
            fatalError()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, cover.superview == nil else { return }
            let controllers = sequence(first: self as UIResponder, next: \.next).compactMap { $0 as? UIViewController }
            guard let room = controllers.lazy.compactMap(\.sheetPresentationController?.containerView).first
            else { return }
            cover.frame = room.bounds
            room.insertSubview(cover, at: 0)
            room.accessibilityViewIsModal = true
        }

        @objc private func touched() {
            close()
        }
    }
}
