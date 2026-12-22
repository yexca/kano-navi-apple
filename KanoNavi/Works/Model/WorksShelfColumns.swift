import CoreGraphics

/// How many tiles of a shelf fit side by side in its width.
nonisolated enum WorksShelfColumns {
    /// The most tiles at least `minimumTileWidth` wide, `spacing` apart,
    /// that fit in `width`; at least one, so a narrow shelf still shows
    /// its first tile.
    static func count(width: CGFloat, minimumTileWidth: CGFloat, spacing: CGFloat) -> Int {
        guard width > 0, minimumTileWidth > 0 else { return 1 }
        return max(1, Int(((width + spacing) / (minimumTileWidth + spacing)).rounded(.down)))
    }

    /// The columns that spread `tiles` tiles evenly when at most `most` fit
    /// side by side: one row when they all fit, else rows as equal as they
    /// can be, so five tiles make rows of three and two, not four and one.
    static func evenCount(tiles: Int, most: Int) -> Int {
        guard tiles > most, most > 0 else { return max(1, tiles) }
        let rows = (tiles + most - 1) / most
        return (tiles + rows - 1) / rows
    }
}
