import SwiftUI

/// The colours a page can have in the place of white and black.
enum PageColour: String, CaseIterable {
    case slate, linen, sand, ivory

    /// The page and its words, in the light or in the dark.
    func values(isDark: Bool) -> (page: Color, text: Color) {
        let (page, text): (UInt32, UInt32) = switch self {
        case .slate: isDark ? (0x0C0C0E, 0xA9A9B0) : (0x45464C, 0xCFCFD5)
        case .linen: isDark ? (0x1F1E1C, 0xF1EFEA) : (0xECEAE5, 0x1E1B19)
        case .sand: isDark ? (0x40382D, 0xF4EBDA) : (0xEEDFC6, 0x33281F)
        case .ivory: isDark ? (0x1B180F, 0xFBF7E9) : (0xFDF9EE, 0x14120A)
        }
        return (Color(hex: page), Color(hex: text))
    }
}
