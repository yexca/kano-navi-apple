import SwiftUI

/// Tiles in equal columns, each row as tall as its tallest tile. It measures
/// every tile up front: a lazy grid inside a scrolling page only estimates
/// the height of what is off screen, and correcting that estimate moves the
/// page back against a scroll up.
struct WorksTileGrid: Layout {
    /// The narrowest a tile gets.
    let minimumTileWidth: CGFloat
    var spacing: CGFloat = 12
    /// Whether the tiles fill each row as evenly as they can, rather than
    /// leaving the columns the width holds empty.
    var spreadsEvenly = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = width(for: proposal, tiles: subviews.count)
        let heights = rowHeights(of: subviews, width: width)
        return CGSize(
            width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(heights.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let columns = columns(for: bounds.width, tiles: subviews.count)
        let tileWidth = tileWidth(columns: columns, width: bounds.width)
        var y = bounds.minY
        for (row, height) in rowHeights(of: subviews, width: bounds.width).enumerated() {
            let first = row * columns
            for index in first..<min(first + columns, subviews.count) {
                subviews[index].place(
                    at: CGPoint(x: bounds.minX + CGFloat(index - first) * (tileWidth + spacing), y: y),
                    proposal: ProposedViewSize(width: tileWidth, height: height))
            }
            y += height + spacing
        }
    }

    /// The width offered, or one row of the narrowest tiles without a
    /// definite offer.
    private func width(for proposal: ProposedViewSize, tiles: Int) -> CGFloat {
        if let width = proposal.width, width.isFinite {
            return width
        }
        return minimumTileWidth * CGFloat(tiles) + spacing * CGFloat(max(tiles - 1, 0))
    }

    private func columns(for width: CGFloat, tiles: Int) -> Int {
        let most = WorksShelfColumns.count(width: width, minimumTileWidth: minimumTileWidth, spacing: spacing)
        return spreadsEvenly ? WorksShelfColumns.evenCount(tiles: tiles, most: most) : most
    }

    private func tileWidth(columns: Int, width: CGFloat) -> CGFloat {
        max(0, (width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private func rowHeights(of subviews: Subviews, width: CGFloat) -> [CGFloat] {
        let columns = columns(for: width, tiles: subviews.count)
        let proposal = ProposedViewSize(width: tileWidth(columns: columns, width: width), height: nil)
        return stride(from: 0, to: subviews.count, by: columns).map { first in
            subviews[first..<min(first + columns, subviews.count)]
                .map { $0.sizeThatFits(proposal).height }.max() ?? 0
        }
    }
}
