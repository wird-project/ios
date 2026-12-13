import Foundation
import WirdDomain

/// What an āyah's menu does, and what VoiceOver offers on it.
enum AyahAct {
    case stopHere, translation, addBookmark, removeBookmark, addToProgram, copy, share, settings

    /// The menu's groups, in its order. Read freely it has a bookmark; in a share, which has none, «I Stopped Here». A
    /// translation is there in English alone.
    static func groups(in language: WirdLanguage, bookmark: AyahAct?) -> [[AyahAct]] {
        [
            (bookmark == nil ? [.stopHere] : []) + (language == .english ? [.translation] : []),
            (bookmark.map { [$0] } ?? []) + [.addToProgram],
            [.copy, .share],
        ].filter { !$0.isEmpty }
    }

    var title: LocalizedStringResource {
        switch self {
        case .stopHere: "I Stopped Here"
        case .translation: "Translation"
        case .addBookmark: "Add Bookmark"
        case .removeBookmark: "Remove Bookmark"
        case .addToProgram: "Add to a Program…"
        case .copy: "Copy"
        case .share: "Share"
        case .settings: "Themes & Settings"
        }
    }

    var symbol: String {
        switch self {
        case .stopHere: "mappin"
        case .translation: "captions.bubble"
        case .addBookmark: "bookmark"
        case .removeBookmark: "bookmark.slash"
        case .addToProgram: "text.badge.plus"
        case .copy: "document.on.document"
        case .share: "square.and.arrow.up"
        case .settings: "textformat.size"
        }
    }
}
