import SwiftUI

/// A page's colour, and what stands on it. All of it comes from the one colour of its words.
nonisolated struct GroundColour: Equatable {
    let page: Color
    let text: Color
    /// The box at a reading's end.
    let box: Color
    let isDark: Bool
    /// Increase Contrast is on: what is said quieter than the text is said as loud.
    let isStrong: Bool

    var small: Color { isStrong ? text : text.opacity(0.85) }
    /// What the muṣḥaf shows as read.
    var read: Color { isStrong ? text : text.opacity(0.65) }
    var faint: Color { text.opacity(0.25) }
}

extension GroundColour {
    /// The colour as the phone shows it now. Slate is dark in the light too, and its box is darker than it.
    init(_ colour: PageColour, in phone: ColorScheme, _ contrast: ColorSchemeContrast) {
        let isDark = phone == .dark
        let (page, text) = colour.values(isDark: isDark)
        let standsDark = isDark || colour == .slate
        let isStrong = contrast == .increased
        self.init(
            page: page, text: isStrong ? (standsDark ? .white : .black) : text,
            box: colour == .slate && !isDark ? Color(hex: 0x3D3E43) : page.mix(with: text, by: 0.08, in: .device),
            isDark: standsDark, isStrong: isStrong
        )
    }
}
