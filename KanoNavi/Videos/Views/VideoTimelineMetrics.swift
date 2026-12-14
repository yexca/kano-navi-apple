import CoreGraphics

/// The video timeline's arrangement for the room a window has: on the phone
/// a feed of one video per row, and in a wide window (a Mac window, iPad at
/// regular width) a grid that adds columns as the window widens, as a video
/// library on a desktop does.
///
/// Headers, notes and notices take the items' margin, so their text lines up
/// with the leading edge of the covers in either arrangement.
nonisolated struct VideoTimelineMetrics: Equatable, Sendable {
    /// Whether the videos are laid out in columns.
    var isGrid: Bool
    /// The margin of the whole timeline on each side, outside the items' own.
    var listInset: CGFloat
    /// Each item's margin on each side; in the grid two of them make the gap
    /// between columns.
    var itemInset: CGFloat
    /// Each item's margin above and below; two of them make the gap between
    /// rows.
    var itemSpacing: CGFloat

    /// The narrowest a grid column gets at the default text size; it grows
    /// with the text size, so large text gets fewer, wider columns.
    static let minimumColumnWidth: CGFloat = 240

    static func forLayout(_ layout: ScreenLayout) -> VideoTimelineMetrics {
        switch layout {
        case .compact:
            VideoTimelineMetrics(isGrid: false, listInset: 0, itemInset: 16, itemSpacing: 8)
        case .wide:
            VideoTimelineMetrics(isGrid: true, listInset: 12, itemInset: 8, itemSpacing: 12)
        }
    }

    /// The distance from the timeline's edge to the covers, headers and notes.
    var contentMargin: CGFloat { listInset + itemInset }
}
