import CoreGraphics
import Testing

@testable import KanoNavi

struct VideoTimelineMetricsTests {
    @Test func phoneLayoutIsAFeedAtTheStandardMargin() {
        let metrics = VideoTimelineMetrics.forLayout(.compact)

        #expect(metrics.isGrid == false)
        #expect(metrics.contentMargin == 16)
    }

    @Test func wideLayoutIsAGridWhoseGuttersMatchItsMargins() {
        let metrics = VideoTimelineMetrics.forLayout(.wide)

        #expect(metrics.isGrid)
        // Columns sit closer than rows, whose titles need room under them,
        // and no farther apart than the margin at the window's edges.
        #expect(metrics.itemInset * 2 < metrics.itemSpacing * 2)
        #expect(metrics.itemInset * 2 <= metrics.contentMargin)
    }
}
