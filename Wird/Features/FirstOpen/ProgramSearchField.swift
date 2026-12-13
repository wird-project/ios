import SwiftUI

/// Apple's search field under a title of our own: closed in the list, open under the lines. The closed one is only
/// drawn: iOS gives a field the focus back after a menu, which would open the search.
struct ProgramSearchField: UIViewRepresentable {
    @Binding var text: String
    let isOpen: Bool

    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.locale) private var locale

    func makeUIView(context: Context) -> UISearchBar {
        let bar = UISearchBar()
        bar.searchBarStyle = .minimal
        bar.delegate = context.coordinator
        bar.isUserInteractionEnabled = isOpen
        bar.searchTextField.borderStyle = .none
        bar.searchTextField.backgroundColor = .tertiarySystemFill
        bar.searchTextField.layer.cornerRadius = 22
        bar.searchTextField.clipsToBounds = true
        bar.searchTextField.leftView?.tintColor = .secondaryLabel
        bar.searchTextField.accessibilityLabel = String(localized: "Search Programs", locale: locale)
        if isOpen {
            Task { bar.becomeFirstResponder() }
        }
        return bar
    }

    func updateUIView(_ bar: UISearchBar, context: Context) {
        context.coordinator.field = self
        bar.placeholder = textSize.isAccessibilitySize
            ? String(localized: "Search", locale: locale)
            : String(localized: "Search Programs", locale: locale)
        if bar.text != text {
            bar.text = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(field: self)
    }

    final class Coordinator: NSObject, UISearchBarDelegate {
        var field: ProgramSearchField

        init(field: ProgramSearchField) {
            self.field = field
        }

        func searchBarShouldBeginEditing(_: UISearchBar) -> Bool {
            field.isOpen
        }

        func searchBar(_: UISearchBar, textDidChange text: String) {
            field.text = text
        }

        func searchBarSearchButtonClicked(_ bar: UISearchBar) {
            bar.resignFirstResponder()
        }
    }
}
