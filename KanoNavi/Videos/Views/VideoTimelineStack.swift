import SwiftUI

/// The lazy container of the video timeline, marked as the scroll target
/// layout: a stack of one video per row, or an adaptive grid whose columns
/// are at least `VideoTimelineMetrics.minimumColumnWidth` wide. Its content
/// puts every row that spans the width (headers, notes, the next-page row) in
/// a section header or footer, which the grid draws across all columns.
struct VideoTimelineStack<Content: View>: View {
    let metrics: VideoTimelineMetrics
    @ViewBuilder let content: Content

    @ScaledMetric(relativeTo: .body) private var minimumColumnWidth = VideoTimelineMetrics.minimumColumnWidth

    var body: some View {
        if metrics.isGrid {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 0) {
                content
            }
            .scrollTargetLayout()
            .padding(.horizontal, metrics.listInset)
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                content
            }
            .scrollTargetLayout()
            .padding(.horizontal, metrics.listInset)
        }
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: minimumColumnWidth), spacing: 0, alignment: .top)]
    }
}
