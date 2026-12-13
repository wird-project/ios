import SwiftUI
import WirdDomain

/// The reader's three views: the text being said alone, every text one under the other, a page at a time.
enum ReadingMode: String, CaseIterable {
    case lines, scroll, page

    /// What a Program, and a Program of the Qur'an, opens in until the reader chooses.
    static let ofPrograms = lines

    var name: LocalizedStringKey {
        switch self {
        case .lines: "reading-themes-settings.view-lines"
        case .scroll: "reading-themes-settings.view-scroll"
        case .page: "reading-themes-settings.view-page"
        }
    }

    var symbol: String {
        switch self {
        case .lines: "text.aligncenter"
        case .scroll: "scroll"
        case .page: "book.pages"
        }
    }
}
