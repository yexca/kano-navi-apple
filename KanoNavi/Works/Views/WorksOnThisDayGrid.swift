import SwiftUI

/// On This Day in a wide window: its works as a grid of tiles under the
/// heading.
struct WorksOnThisDayGrid: View {
    let entries: [WorksOnThisDay.Entry]

    @ScaledMetric(relativeTo: .body) private var tileWidth: CGFloat = 300

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(.Works.onThisDay)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: tileWidth), spacing: 12, alignment: .top)],
                alignment: .leading, spacing: 12
            ) {
                ForEach(entries) { entry in
                    WorksOnThisDayRow(entry: entry)
                        .buttonStyle(.plain)
                        .worksTile()
                }
            }
        }
    }
}
