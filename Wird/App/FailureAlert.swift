import SwiftUI
import UIKit
import WirdStore

extension View {
    /// Says it where a change was not saved or a reading did not open, whatever screen asked for it.
    func saysWhatFailed(in models: AppModels) -> some View {
        modifier(FailureAlert(database: models.stores.database, openings: models.openings))
    }
}

/// It stands in a window of its own: the sheet that made the change often closes with it, and would take an alert of
/// its own away.
private struct FailureAlert: ViewModifier {
    let database: UserDatabase
    let openings: Openings

    @State private var window: UIWindow?

    func body(content: Content) -> some View {
        content
            // The launch saves too, before there is a screen to say it on.
            .onChange(of: database.trouble, initial: true) { sayNotSaved() }
            .onChange(of: openings.didNotOpen) { _, didNotOpen in
                if didNotOpen {
                    sayNotOpened()
                }
            }
    }

    private func sayNotSaved() {
        guard let trouble = database.trouble, trouble != .unread else { return }
        let isUnsaved = trouble == .unsaved
        let alert = UIAlertController(
            title: String(localized: "Not Saved"),
            message: isUnsaved
                ? String(localized: """
                Your last change isn’t saved yet. If this iPhone has no space left, free some, then try again.
                """)
                : String(localized: "Your last change wasn’t kept. Make it again."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(
            title: isUnsaved ? String(localized: "Cancel") : String(localized: "Close"), style: .cancel
        ) { _ in
            close()
            database.dismissTrouble()
        })
        if isUnsaved {
            let again = UIAlertAction(title: String(localized: "Try Again"), style: .default) { _ in
                close()
                database.save()
                sayNotSaved()
            }
            alert.addAction(again)
            alert.preferredAction = again
        }
        show(alert)
    }

    private func sayNotOpened() {
        let alert = UIAlertController(
            title: String(localized: "This text didn’t open."), message: nil, preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "Close"), style: .cancel) { _ in
            close()
            openings.didNotOpen = false
        })
        show(alert)
    }

    private func show(_ alert: UIAlertController) {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
        else { return }
        let over = UIWindow(windowScene: scene)
        over.windowLevel = .alert
        over.rootViewController = UIViewController()
        over.makeKeyAndVisible()
        over.rootViewController?.present(alert, animated: true)
        window = over
    }

    private func close() {
        window?.isHidden = true
        window = nil
    }
}
