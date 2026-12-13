import SwiftUI

/// The face the Qurʾān is set in outside the muṣḥaf's pages. The app registers its file; the notification does so too.
public enum QuranFace {
    /// The font's own name, which is not its file's.
    public static let postScriptName = "KFGQPCHAFSUthmanicScript-Regula"
    /// The font's file.
    public static let resourceName = "UthmanicHafs_V22"
    /// The kind of the font's file.
    public static let resourceExtension = "ttf"

    /// The face at a size that grows with the reader's text size, as `style` does.
    public static func font(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(postScriptName, size: size, relativeTo: style)
    }

    /// The face at this size, whatever the reader's text size.
    public static func font(fixedSize size: CGFloat) -> Font {
        .custom(postScriptName, fixedSize: size)
    }
}
