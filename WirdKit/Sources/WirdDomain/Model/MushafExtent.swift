import Foundation

/// How much of the muṣḥaf a range fills.
public struct MushafExtent: Sendable, Equatable {
    /// Printed lines of āyāt, its sūrahs' headings and basmalas left out.
    public let lines: Int
    /// The first page it is printed on to the last.
    public let pages: ClosedRange<Int>

    public init(lines: Int, pages: ClosedRange<Int>) {
        self.lines = lines
        self.pages = pages
    }
}
