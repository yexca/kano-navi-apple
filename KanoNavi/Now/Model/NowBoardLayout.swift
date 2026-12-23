import CoreGraphics

/// How the Now tab arranges its board: one list, or the dashboard of a wide
/// window with room for the spotlight and Coming Up side by side.
nonisolated enum NowBoardLayout: Equatable, Sendable {
    /// Every section in one list, in the readable column.
    case oneColumn
    /// One page: the banner across the window, the spotlight beside Coming
    /// Up, then On Sale and Latest Videos across it.
    case dashboard

    /// The layout for a window of `width`: the dashboard only in a wide
    /// layout at least `dashboardMinimumWidth` wide.
    static func forWindow(
        _ layout: ScreenLayout, width: CGFloat, dashboardMinimumWidth: CGFloat
    ) -> NowBoardLayout {
        guard layout == .wide, width >= dashboardMinimumWidth else { return .oneColumn }
        return .dashboard
    }

    /// The padding on each side that centres content at most `maximumWidth`
    /// wide in a container of `width`; none in a narrower container.
    static func centeringPadding(width: CGFloat, maximumWidth: CGFloat) -> CGFloat {
        max(0, ((width - maximumWidth) / 2).rounded(.down))
    }

    /// The dashboard banner's height under the bar, for a page of `width`:
    /// a share of the width, so a wide window crops the picture no more than
    /// a narrow one, within limits that keep the spotlight on the first
    /// screen.
    static func bannerHeight(width: CGFloat) -> CGFloat {
        min(max(width * 0.13, 108), 200).rounded()
    }
}
