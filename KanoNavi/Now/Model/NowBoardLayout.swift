import CoreGraphics

/// How the Now tab arranges its board: one list, or the two-column
/// dashboard of a wide window with room for both columns.
nonisolated enum NowBoardLayout: Equatable, Sendable {
    /// Every section in one list, in the readable column.
    case oneColumn
    /// The spotlight and Coming Up in a main column, beside a side column
    /// with the profile card, On Sale and the freshness line.
    case dashboard

    /// The layout for a window of `width`: the dashboard only in a wide
    /// layout with room for the side column and the narrowest main column.
    static func forWindow(
        _ layout: ScreenLayout, width: CGFloat, sideColumnWidth: CGFloat, mainColumnMinimumWidth: CGFloat
    ) -> NowBoardLayout {
        guard layout == .wide, width >= sideColumnWidth + mainColumnMinimumWidth else { return .oneColumn }
        return .dashboard
    }

    /// The padding on each side that centres content at most `maximumWidth`
    /// wide in a container of `width`; none in a narrower container.
    static func centeringPadding(width: CGFloat, maximumWidth: CGFloat) -> CGFloat {
        max(0, ((width - maximumWidth) / 2).rounded(.down))
    }
}
