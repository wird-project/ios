import SwiftUI

/// The washes over a picture, and the words and lines that stand on it.
extension ShapeStyle where Self == Color {
    static var pictureHairline: Color { .white.opacity(0.2) }
    static var cardTextSmall: Color { .white.opacity(0.7) }
    static var pictureWash: Color { .black.opacity(0.32) }
    static var pictureWashMushaf: Color { .black.opacity(0.3) }
    static var cardWash: Color { .black.opacity(0.35) }
    static var cardFadeMiddle: Color { .black.opacity(0.6) }
    static var cardFadeFoot: Color { .black.opacity(0.76) }
}
