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
}
