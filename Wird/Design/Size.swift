import CoreGraphics

/// The sizes that have a name in `DESIGN.md` and stand in more than one view.
enum Size {
    /// A Program's picture in a row.
    static let rowPicture: CGFloat = 48
    /// A Program's picture on a wide card.
    static let cardPicture: CGFloat = 56
    /// The least height of a wide card, and of a row in a box of its own.
    static let card: CGFloat = 72
    /// A wide card in a row that slides, narrower than the column so that the next one shows.
    static let cardInRow: CGFloat = 330
}
