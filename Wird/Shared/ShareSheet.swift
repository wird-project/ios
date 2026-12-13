import UIKit

extension UIActivityViewController {
    /// A menu's item can't be a `ShareLink`, nor can an act of VoiceOver.
    static func share(_ words: String) {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first {
            $0.activationState == .foregroundActive
        }
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController, !next.isBeingDismissed {
            top = next
        }
        top?.present(UIActivityViewController(activityItems: [words], applicationActivities: nil), animated: true)
    }
}
