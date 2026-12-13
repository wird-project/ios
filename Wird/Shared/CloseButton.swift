import SwiftUI

/// The × of a page whose changes are kept only at its end: it asks before they are lost.
struct CloseButton: View {
    let hasChanges: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var isAsking = false

    var body: some View {
        Button(role: .close) {
            if hasChanges {
                isAsking = true
            } else {
                dismiss()
            }
        }
        .discardQuestion($isAsking, discard: dismiss.callAsFunction)
    }
}

extension View {
    /// Asks what × asks where the sheet is swiped away with changes in it.
    func asksBeforeLosing(_ hasChanges: Bool) -> some View {
        modifier(SheetQuestion(hasChanges: hasChanges))
    }

    fileprivate func discardQuestion(_ isAsking: Binding<Bool>, discard: @escaping () -> Void) -> some View {
        confirmationDialog("discard-changes.question", isPresented: isAsking, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive, action: discard)
            Button("Keep Editing") {}
        }
    }
}

private struct SheetQuestion: ViewModifier {
    let hasChanges: Bool

    @Environment(\.dismiss) private var dismiss
    @State private var isAsking = false

    func body(content: Content) -> some View {
        content
            .interactiveDismissDisabled(hasChanges)
            .background { DismissAttempt(hasChanges: hasChanges) { isAsking = true }.accessibilityHidden(true) }
            .discardQuestion($isAsking, discard: dismiss.callAsFunction)
    }
}

/// Says when the reader tried to swipe a held sheet away, or to leave it with VoiceOver's two-finger scrub. SwiftUI
/// does not say it, and its `dismissalConfirmationDialog` lets a sheet go without asking. UIKit tells the one delegate
/// that SwiftUI already is, so this stands before it and passes the rest on.
private struct DismissAttempt: UIViewControllerRepresentable {
    let hasChanges: Bool
    let onAttempt: () -> Void

    func makeUIViewController(context _: Context) -> ChangesHolder {
        ChangesHolder()
    }

    func updateUIViewController(_ holder: ChangesHolder, context _: Context) {
        (holder.hasChanges, holder.onAttempt) = (hasChanges, onAttempt)
    }
}

extension UIWindow {
    /// Closes every sheet and reader over the tabs, wherever it was opened. Where one of them holds changes that are
    /// not kept yet, nothing closes: it asks what its × asks. So does a page under them, where the pages are left too.
    /// Gives whether all is closed.
    func closeAll(withPages: Bool) async -> Bool {
        guard let root = rootViewController else { return true }
        let closing = withPages ? root : root.presentedViewController
        if let holder = closing.map(Self.holders)?.last(where: \.hasChanges) {
            holder.onAttempt()
            return false
        }
        if root.presentedViewController != nil {
            await withCheckedContinuation { closed in root.dismiss(animated: true) { closed.resume() } }
        }
        return true
    }

    /// Those that are open, the one on top last. A tab that is not shown stays as it is.
    private static func holders(under page: UIViewController) -> [ChangesHolder] {
        let pages = (page as? UITabBarController)?.selectedViewController.map { [$0] } ?? page.children
        let isPresenting = page.presentedViewController?.presentingViewController === page
        return [page as? ChangesHolder].compactMap(\.self) + pages.flatMap(holders)
            + (isPresenting ? page.presentedViewController.map(holders) ?? [] : [])
    }
}

/// Stands in a page whose changes are kept only at its end.
private final class ChangesHolder: UIViewController, UIAdaptivePresentationControllerDelegate {
    var hasChanges = false
    var onAttempt: () -> Void = {}
    private nonisolated(unsafe) weak var theirs: (any UIAdaptivePresentationControllerDelegate)?

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        guard let sheet = parent?.presentationController, sheet.delegate !== self else { return }
        theirs = sheet.delegate
        sheet.delegate = self
        sheet.presentedViewController.view.accessibilityPerformEscapeBlock = { [weak self, weak sheet] in
            guard let self, sheet?.presentedViewController.isModalInPresentation == true else { return false }
            onAttempt()
            return true
        }
    }

    func presentationControllerDidAttemptToDismiss(_: UIPresentationController) {
        onAttempt()
    }

    override nonisolated func responds(to selector: Selector!) -> Bool {
        super.responds(to: selector) || theirs?.responds(to: selector) == true
    }

    override nonisolated func forwardingTarget(for _: Selector!) -> Any? {
        theirs
    }
}

#if DEBUG
    #Preview {
        Color.clear.sheet(isPresented: .constant(true)) {
            NavigationStack {
                Text(verbatim: "Swipe it away")
                    .toolbar { ToolbarItem(placement: .cancellationAction) { CloseButton(hasChanges: true) } }
            }
            .asksBeforeLosing(true)
        }
    }
#endif
