import SwiftUI

/// An āyah's lines as one shape, as a selection stands, with its outer corners rounded.
struct LiftedLines {
    private static let corner: CGFloat = 10

    let lines: [CGRect]

    var path: Path {
        let left = lines.map(\.minX).min() ?? 0
        let right = lines.map(\.maxX).max() ?? 0
        let grown = lines.enumerated().map { row, line in
            let top: CGFloat = row == 0 ? 4 : 0
            let foot: CGFloat = row == lines.count - 1 ? 4 : 0
            // The print's full lines end a hair apart.
            let minX = line.minX - left < Self.corner ? left : line.minX
            let maxX = right - line.maxX < Self.corner ? right : line.maxX
            return CGRect(x: minX - 6, y: line.minY - top, width: maxX - minX + 12, height: line.height + top + foot)
        }
        func radius(_ edge: CGFloat, beside row: Int) -> CGFloat {
            grown.indices.contains(row) && (grown[row].minX - 0.5 ... grown[row].maxX + 0.5).contains(edge)
                ? 0
                : Self.corner
        }
        return grown.indices.reduce(Path()) { whole, row in
            let line = grown[row]
            return whole.union(Path(roundedRect: line, cornerRadii: RectangleCornerRadii(
                topLeading: radius(line.minX, beside: row - 1), bottomLeading: radius(line.minX, beside: row + 1),
                bottomTrailing: radius(line.maxX, beside: row + 1), topTrailing: radius(line.maxX, beside: row - 1)
            )))
        }
    }
}
