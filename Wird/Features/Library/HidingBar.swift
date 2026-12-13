import CoreGraphics

/// A page's bar, which goes as the reader reads down and comes back as they turn up.
struct HidingBar: Equatable {
    private(set) var isShown = true
    /// Where the scroll last turned. The bar changes only once the page has gone on 24 points from it.
    private var turn: CGFloat = 0

    /// The page stands at `offset`, and `top` is where it begins.
    mutating func scroll(to offset: CGFloat, top: CGFloat) {
        if offset - top < 1 {
            isShown = true
            turn = offset
        } else if isShown ? offset > turn + 24 : offset < turn - 24 {
            isShown.toggle()
            turn = offset
        } else {
            turn = isShown ? min(turn, offset) : max(turn, offset)
        }
    }
}
