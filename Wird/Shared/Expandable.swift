import SwiftUI
import UIKit

/// What VoiceOver reads of a row that opens in place. SwiftUI says «expanded» and «collapsed» of its own groups only.
struct Expandable: UIViewRepresentable {
    let words: String
    let isOpen: Bool
    var traits: UIAccessibilityTraits = .button
    let toggle: () -> Void

    func makeUIView(context _: Context) -> Element {
        Element()
    }

    func updateUIView(_ element: Element, context _: Context) {
        element.isAccessibilityElement = true
        element.accessibilityTraits = traits
        element.accessibilityLabel = words
        element.accessibilityExpandedStatus = isOpen ? .expanded : .collapsed
        element.toggle = toggle
    }

    final class Element: UIView {
        var toggle: () -> Void = {}

        override func accessibilityActivate() -> Bool {
            toggle()
            return true
        }
    }
}
