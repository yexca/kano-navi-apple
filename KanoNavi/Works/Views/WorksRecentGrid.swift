import KanoNaviCore
import SwiftUI

/// The videos newer than the collection in a wide window: a grid of tiles
/// above the uploads, a few at first and the rest on request.
struct WorksRecentGrid: View {
    let recent: WorksRecentUploads
    let columns: [GridItem]

    @Environment(\.locale) private var locale
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(.Works.recentTitle)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                ForEach(recent.shown(expanded: isExpanded)) { video in
                    WorksRecentRow(video: video)
                        .worksTile()
                }
            }
            HStack(alignment: .firstTextBaseline) {
                Text(.Works.recentSince(WorksDateFormat.date(recent.since, locale: locale), recent.total))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 12)
                if recent.collapsedCount > 0 {
                    Button(action: toggle) {
                        Text(
                            isExpanded ? .Works.recentShowFewer : .Works.recentShowMore(recent.collapsedCount)
                        )
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func toggle() {
        withAnimation {
            isExpanded.toggle()
        }
    }
}
