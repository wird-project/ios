import SwiftUI

/// Capsules side by side, wrapping onto the next line, 8 apart.
struct Flow: Layout {
    private static let gap: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let rows = rows(subviews, width: proposal.width ?? .infinity)
        return CGSize(
            width: proposal.width ?? rows.map(\.width).max() ?? 0,
            height: rows.last.map { $0.top + $0.height } ?? 0
        )
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        for row in rows(subviews, width: bounds.width) {
            var left = bounds.minX
            for index in row.items {
                let size = Self.size(of: subviews[index], within: bounds.width)
                subviews[index].place(at: CGPoint(x: left, y: bounds.minY + row.top), proposal: ProposedViewSize(size))
                left += size.width + Self.gap
            }
        }
    }

    /// Its own size, or the row's width with the words wrapped where it is wider.
    private static func size(of subview: LayoutSubview, within width: CGFloat) -> CGSize {
        let size = subview.sizeThatFits(.unspecified)
        return size.width <= width ? size : subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    private struct Row {
        var items: [Int] = []
        var width: CGFloat = 0
        var top: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = Self.size(of: subviews[index], within: width)
            if !row.items.isEmpty, row.width + Self.gap + size.width > width {
                rows.append(row)
                row = Row(top: row.top + row.height + Self.gap)
            }
            row.width += (row.items.isEmpty ? 0 : Self.gap) + size.width
            row.height = max(row.height, size.height)
            row.items.append(index)
        }
        return rows + [row]
    }
}
