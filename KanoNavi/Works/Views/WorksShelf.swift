import SwiftUI

/// A shelf of the wide Works entry: the area's heading with its count and
/// See All, over one row of its newest items.
struct WorksShelf<Item: Identifiable, Tile: View>: View {
    let title: LocalizedStringResource
    let count: Int
    let destination: WorksDestination
    /// Names the See All link for UI tests.
    let identifier: String
    /// The newest items first; the row shows as many as fit.
    let items: [Item]
    let minimumTileWidth: CGFloat
    @ViewBuilder let tile: (Item) -> Tile

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorksShelfHeader(title: title, count: count, destination: destination, identifier: identifier)
            if items.isEmpty == false {
                WorksShelfRow(items: items, minimumTileWidth: minimumTileWidth, tile: tile)
            }
        }
    }
}
