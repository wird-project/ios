import Foundation

/// A Program's texts as a reminder carries them, every line of each, for the notification held open to show as the
/// reader's settings stand when it is opened.
public struct HeldOpen: Codable, Equatable, Sendable {
    /// Where the texts stand in the notification's `userInfo`.
    public static let key = "heldOpen"
    /// Where the app leaves the reader's settings for the notification to read: the group both `Info.plist` files name.
    public static var settings: UserDefaults? {
        UserDefaults(suiteName: Bundle.main.object(forInfoDictionaryKey: "AppGroup") as? String)
    }

    /// The settings that say which lines are shown, and how large.
    private static let shared = [
        SettingKey.arabic, SettingKey.translation, SettingKey.transliteration, SettingKey.textSize,
    ]

    /// Leaves those of the reader's settings that changed where the notification reads them.
    public static func share(_ settings: UserDefaults, to notification: UserDefaults? = Self.settings) {
        for key in shared {
            let (kept, changed) = (notification?.object(forKey: key), settings.object(forKey: key))
            if (kept as? NSObject) != (changed as? NSObject) {
                notification?.set(changed, forKey: key)
            }
        }
    }

    /// What is said, in order.
    public let texts: [HeldText]
    /// The reader's language is read right to left, so the panel stands mirrored.
    public let isRightToLeft: Bool

    public init(texts: [HeldText], isRightToLeft: Bool) {
        self.texts = texts
        self.isRightToLeft = isRightToLeft
    }
}

/// One Practice of a Program as its reminder carries it.
public struct HeldText: Codable, Equatable, Sendable {
    /// Which of a text's lines this is.
    public enum Kind: String, Codable, Sendable {
        case arabic, translation, transliteration, note
    }

    /// One line and what it is.
    public struct Line: Codable, Equatable, Sendable {
        /// What the text is, which decides its face.
        public let kind: Kind
        /// The words.
        public let text: String

        public init(kind: Kind, text: String) {
            self.kind = kind
            self.text = text
        }
    }

    /// A Qurʾān passage longer than one printed page, named in place of its words.
    public struct Named: Codable, Equatable, Sendable {
        /// The sūrah whose name the print writes, where the passage is one whole sūrah.
        public let sign: Int?
        /// What is read, as its name.
        public let reading: String
        /// A juzʾ's or a ḥizb's bounds.
        public let part: String?
        /// The pages it fills.
        public let pages: String

        public init(sign: Int?, reading: String, part: String?, pages: String) {
            self.sign = sign
            self.reading = reading
            self.part = part
            self.pages = pages
        }
    }

    /// Whether it is the Qurʾān's, drawn in its own face.
    public let isQuran: Bool
    /// The lines, in order.
    public let lines: [Line]
    /// «100 times», where it is counted to a number.
    public let count: String?
    /// A reading too long to show, by its name.
    public var named: Named?
    /// Said in the text's place where its words did not open.
    public var failed: String?

    public init(isQuran: Bool, lines: [Line], count: String?, named: Named? = nil, failed: String? = nil) {
        self.isQuran = isQuran
        self.lines = lines
        self.count = count
        self.named = named
        self.failed = failed
    }
}
