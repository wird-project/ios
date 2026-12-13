import CoreText
import os
import SwiftUI
import UserNotifications
import UserNotificationsUI
import WirdUI

final class NotificationViewController: UIViewController, UNNotificationContentExtension {
    /// The app this extension comes in, whose faces it draws with.
    static let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()

    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Wird", category: "notification")

    /// What of the screen's height iOS shows of a panel whole, over its one action: asked for more, it lays the panel
    /// out taller than it shows, and the panel's foot is never seen.
    private static let shown = 0.6

    /// The panel, filled again where another reminder of the same Program comes while it is open.
    private var hosted: UIHostingController<HeldOpenView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        let face = Self.app.appending(path: QuranFace.resourceName).appendingPathExtension(QuranFace.resourceExtension)
        var failure: Unmanaged<CFError>?
        if !CTFontManagerRegisterFontsForURL(face as CFURL, .process, &failure) {
            let error = failure?.takeRetainedValue()
            Self.log
                .fault("The Qurʾān's face did not load: \(error.map(String.init(describing:)) ?? "", privacy: .public)")
        }
    }

    func didReceive(_ notification: UNNotification) {
        let content = notification.request.content
        let held = Self.texts(of: content)
        let panel = HeldOpenView(
            name: content.title, time: content.body, texts: held.texts, isRightToLeft: held.isRightToLeft
        )
        let hosted = hosted ?? host(panel)
        hosted.rootView = panel
        let width = view.bounds.width
        let fit = hosted.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
        let shown = (view.window?.windowScene?.screen.bounds.height ?? width * 2) * Self.shown
        preferredContentSize = CGSize(width: width, height: min(fit, shown))
    }

    private func host(_ panel: HeldOpenView) -> UIHostingController<HeldOpenView> {
        let hosted = UIHostingController(rootView: panel)
        hosted.safeAreaRegions = []
        addChild(hosted)
        hosted.view.frame = view.bounds
        hosted.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(hosted.view)
        hosted.didMove(toParent: self)
        self.hosted = hosted
        return hosted
    }

    /// What the reminder carries, or the app's own words that it did not open.
    private static func texts(of content: UNNotificationContent) -> HeldOpen {
        do {
            return try JSONDecoder().decode(HeldOpen.self, from: content.userInfo[HeldOpen.key] as? Data ?? Data())
        } catch {
            log.error("The texts of a reminder could not be read: \((error as NSError).code, privacy: .public)")
            let words = Bundle(url: app) ?? .main
            let failed = String(localized: "This text didn’t open.", bundle: words)
            return HeldOpen(
                texts: [HeldText(isQuran: false, lines: [], count: nil, failed: failed)],
                isRightToLeft: words.preferredLocalizations.first == "ar"
            )
        }
    }
}
