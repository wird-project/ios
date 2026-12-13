import CoreGraphics

/// The corners that have a name in `DESIGN.md`.
enum Corner {
    /// A small picture, and a field in a row.
    static let picture: CGFloat = 8
    /// A chip of My Wird.
    static let chip: CGFloat = 10
    /// A picture or a ground to choose, and a text button that can run to many lines.
    static let tile: CGFloat = 12
    /// A wide card, and a box of rows that the app draws itself.
    static let card: CGFloat = 16
    /// A large card.
    static let cardLarge: CGFloat = 20
    /// A frosted box of rows over a picture, as the system's own boxes of rows.
    static let rows: CGFloat = 26
    /// A box over a picture.
    static let pictureBox: CGFloat = 32
}
