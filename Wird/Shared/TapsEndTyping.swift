import SwiftUI

/// Any touch outside a text field closes the keyboard, without taking the touch from what it lands on.
struct TapsEndTyping: UIViewRepresentable {
    func makeUIView(context: Context) -> Watcher {
        Watcher()
    }

    func updateUIView(_ view: Watcher, context: Context) {}

    final class Watcher: UIView, UIGestureRecognizerDelegate {
        private lazy var tap: UITapGestureRecognizer = {
            let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
            tap.cancelsTouchesInView = false
            tap.delegate = self
            return tap
        }()

        override func willMove(toWindow window: UIWindow?) {
            self.window?.removeGestureRecognizer(tap)
            window?.addGestureRecognizer(tap)
        }

        @objc private func tapped() {
            window?.endEditing(true)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let window else { return false }
            return !Self.fields(in: window).contains {
                $0.bounds.insetBy(dx: 0, dy: -8).contains(touch.location(in: $0))
            }
        }

        private static func fields(in view: UIView) -> [UIView] {
            view is UITextField || view is UITextView ? [view] : view.subviews.flatMap(fields)
        }

        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
