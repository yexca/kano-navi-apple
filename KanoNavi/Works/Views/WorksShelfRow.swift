import SwiftUI

/// One row of a shelf: as many of `items` as fit the width side by side,
/// in their order, each tile at least `minimumTileWidth` wide. The tiles
/// grow to share the width, and the row shows more of them as the window
/// widens; See All leads to the rest.
struct WorksShelfRow<Item: Identifiable, Tile: View>: View {
    let items: [Item]
    let minimumTileWidth: CGFloat
    @ViewBuilder let tile: (Item) -> Tile

    @State private var columnCount = 4

    private static var spacing: CGFloat { 16 }

    var body: some View {
        // A grid, not a lazy grid: the tiles of the row share its height,
        // so a longer title never shrinks the cover beside it.
        Grid(alignment: .topLeading, horizontalSpacing: Self.spacing) {
            GridRow {
                ForEach(items.prefix(columnCount)) { item in
                    tile(item)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
                // A short shelf keeps its tiles at the width of a full one.
                ForEach(0..<max(0, columnCount - items.count), id: \.self) { _ in
                    Color.clear
                        .gridCellUnsizedAxes(.vertical)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { geometry in
            geometry.size.width
        } action: { width in
            columnCount = WorksShelfColumns.count(
                width: width, minimumTileWidth: minimumTileWidth, spacing: Self.spacing)
        }
    }
}
