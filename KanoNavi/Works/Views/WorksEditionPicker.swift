import KanoNaviCore
import SwiftUI

/// The editions of a release in the banner of a wide window as tiles to pick
/// one from; the page around them shows the one picked.
struct WorksEditionPicker: View {
    let summaries: [WorksEditionSummary]
    /// Shown for an edition without a cover of its own.
    let releaseCover: WorksImage?
    /// The picked edition's index.
    let picked: Int?
    let minimumTileWidth: CGFloat
    let pick: (Int) -> Void

    /// The gap between tiles.
    static let spacing: CGFloat = 8

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(.Works.editions)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            WorksTileGrid(
                minimumTileWidth: minimumTileWidth, spacing: Self.spacing, spreadsEvenly: true
            ) {
                ForEach(summaries) { summary in
                    WorksEditionTile(
                        summary: summary, releaseCover: releaseCover, isPicked: summary.index == picked
                    ) {
                        pick(summary.index)
                    }
                }
            }
        }
    }
}
